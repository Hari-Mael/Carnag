import argparse
import datetime
import heapq
import json
import math
import os
import pathlib
import re
import sys
import unicodedata

import osmium

ATTRIBUTION = "© OpenStreetMap contributors (ODbL 1.0)"
REF_PATTERN = re.compile(r"^(?:R\.?\s*)?N\.?\s*[ST]?\.?\s*0*(\d{1,3})\s*([A-Za-z]?)$")
LINK_CLASSES = {"motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "road", "motorway_link", "trunk_link", "primary_link", "secondary_link", "tertiary_link"}
UNPAVED = {"unpaved", "dirt", "earth", "ground", "gravel", "sand", "mud", "compacted", "fine_gravel", "laterite"}
PLACE_KINDS = {"city", "town", "village", "suburb", "hamlet"}
NAME_KEYS = ("name", "name:fr", "name:mg", "alt_name", "official_name", "old_name")
OFF_NETWORK_PENALTY = 4.0
SAMPLE_KM = 4.0
MAX_HEADING = 35.0
MAX_SNAP_KM = 5.0
WAYPOINTS = {}


def distance_km(a, b):
    mean = math.radians((a[1] + b[1]) * 0.5)
    return math.hypot((b[0] - a[0]) * math.cos(mean), b[1] - a[1]) * 111.195


def bearing(a, b):
    mean = math.radians((a[1] + b[1]) * 0.5)
    return math.degrees(math.atan2((b[0] - a[0]) * math.cos(mean), b[1] - a[1]))


def wrap(angle):
    return (angle + 180.0) % 360.0 - 180.0


def normalize(text):
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]", "", plain.lower())


def parse_refs(value):
    refs = []
    for part in re.split(r"[;,/]", value or ""):
        match = REF_PATTERN.match(part.strip())
        if match:
            refs.append(f"RN{int(match.group(1))}{match.group(2).lower()}")
    return refs


def read_relation_refs(path):
    refs = {}
    for relation in osmium.FileProcessor(path, osmium.osm.RELATION):
        if relation.tags.get("route") != "road":
            continue
        found = parse_refs(relation.tags.get("ref"))
        for member in relation.members:
            if found and member.type == "w":
                refs.setdefault(member.ref, set()).update(found)
    return refs


def read_data(path):
    relation_refs = read_relation_refs(path)
    coords, graph, roads, places = {}, {}, {}, {}
    processor = osmium.FileProcessor(path).with_locations().with_filter(osmium.filter.KeyFilter("highway", "place"))
    for item in processor:
        if item.is_node():
            if item.tags.get("place") in PLACE_KINDS:
                point = (item.location.lon, item.location.lat)
                for key in NAME_KEYS:
                    for name in (item.tags.get(key) or "").split(";"):
                        if name:
                            places.setdefault(normalize(name), set()).add(point)
            continue
        if not item.is_way():
            continue
        highway = item.tags.get("highway")
        refs = set(parse_refs(item.tags.get("ref"))) | relation_refs.get(item.id, set())
        if highway is None or (not refs and highway not in LINK_CLASSES):
            continue
        nodes = [(n.ref, (n.location.lon, n.location.lat)) for n in item.nodes if n.location.valid()]
        if len(nodes) < 2:
            continue
        surface = item.tags.get("surface")
        dirt = surface in UNPAVED if surface else None
        for ref in refs:
            roads.setdefault(ref, []).append([node_id for node_id, _ in nodes])
        for node_id, point in nodes:
            coords[node_id] = point
        for (a, point_a), (b, point_b) in zip(nodes, nodes[1:]):
            weight = distance_km(point_a, point_b) * (1.0 if refs else OFF_NETWORK_PENALTY)
            graph.setdefault(a, []).append((b, weight, dirt))
            graph.setdefault(b, []).append((a, weight, dirt))
    return coords, graph, roads, places


def join_chains(segments):
    ends = {}
    for index, segment in enumerate(segments):
        ends.setdefault(segment[0], []).append(index)
        ends.setdefault(segment[-1], []).append(index)
    used, chains = set(), []
    for index, segment in enumerate(segments):
        if index in used:
            continue
        used.add(index)
        chain = list(segment)
        for _ in range(2):
            while True:
                following = next((i for i in ends[chain[-1]] if i not in used), None)
                if following is None:
                    break
                used.add(following)
                other = segments[following]
                chain.extend(other[1:] if other[0] == chain[-1] else other[-2::-1])
            chain.reverse()
        chains.append(chain)
    return chains


def simplify(points, tolerance_km):
    if len(points) < 3:
        return points
    keep = {0, len(points) - 1}
    stack = [(0, len(points) - 1)]
    while stack:
        first, last = stack.pop()
        a, b = points[first], points[last]
        scale = math.cos(math.radians(a[1]))
        dx, dy = (b[0] - a[0]) * scale, b[1] - a[1]
        length = dx * dx + dy * dy
        worst, worst_index = 0.0, None
        for index in range(first + 1, last):
            px, py = (points[index][0] - a[0]) * scale, points[index][1] - a[1]
            t = max(0.0, min(1.0, (px * dx + py * dy) / length)) if length else 0.0
            gap = math.hypot(px - t * dx, py - t * dy) * 111.195
            if gap > worst:
                worst, worst_index = gap, index
        if worst > tolerance_km:
            keep.add(worst_index)
            stack += [(first, worst_index), (worst_index, last)]
    return [points[i] for i in sorted(keep)]


def rounded(points):
    return [[round(lon, 5), round(lat, 5)] for lon, lat in points]


def read_circuits(game_data):
    source = game_data.read_text(encoding="utf-8")
    blocks = re.split(r'"id":\s*"(rn[\w-]+)",', source)
    circuits = {}
    for circuit_id, body in zip(blocks[1::2], blocks[2::2]):
        cities = re.findall(r'_city\("([^"]+)",\s*"[^"]+",\s*([\d.]+)', body)
        if cities:
            circuits[circuit_id] = [(name, float(km)) for name, km in cities]
    return circuits


def snap_candidates(name, places, coords, network_nodes):
    candidates = []
    for point in places.get(normalize(re.sub(r"\(.*?\)", "", name)), ()):
        nearby = [n for n in network_nodes if abs(coords[n][0] - point[0]) < 0.06 and abs(coords[n][1] - point[1]) < 0.06]
        if nearby:
            node = min(nearby, key=lambda n: distance_km(coords[n], point))
            if distance_km(coords[node], point) <= MAX_SNAP_KM:
                candidates.append(node)
    return candidates


def shortest_path(graph, start, goal):
    best, previous, queue = {start: 0.0}, {}, [(0.0, start)]
    while queue:
        cost, node = heapq.heappop(queue)
        if node == goal:
            path = [goal]
            while path[-1] != start:
                path.append(previous[path[-1]])
            return path[::-1]
        if cost > best[node]:
            continue
        for neighbour, weight, _ in graph.get(node, ()):
            total = cost + weight
            if total < best.get(neighbour, math.inf):
                best[neighbour], previous[neighbour] = total, node
                heapq.heappush(queue, (total, neighbour))
    return None


def path_length(points):
    return sum(distance_km(a, b) for a, b in zip(points, points[1:]))


def point_at(points, marks, target):
    target = max(0.0, min(marks[-1], target))
    low, high = 0, len(marks) - 1
    while high - low > 1:
        middle = (low + high) // 2
        low, high = (middle, high) if marks[middle] <= target else (low, middle)
    span = marks[high] - marks[low]
    t = (target - marks[low]) / span if span else 0.0
    a, b = points[low], points[high]
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def leg_shape(points, km_from, km_to):
    marks = [0.0]
    for a, b in zip(points, points[1:]):
        marks.append(marks[-1] + distance_km(a, b))
    real_per_game = marks[-1] / (km_to - km_from)
    chord = bearing(points[0], points[-1])
    headings = []
    offset = 0.0
    while km_from + offset < km_to:
        centre = offset * real_per_game
        behind = point_at(points, marks, centre - SAMPLE_KM * 0.5)
        ahead = point_at(points, marks, centre + SAMPLE_KM * 0.5)
        turn = max(-MAX_HEADING, min(MAX_HEADING, wrap(bearing(behind, ahead) - chord)))
        headings.append([round(km_from + offset, 1), round(turn, 1)])
        offset += SAMPLE_KM
    steps = max(1, int(marks[-1] / 0.5))
    samples = [point_at(points, marks, marks[-1] * i / steps) for i in range(steps + 1)]
    bearings = [bearing(a, b) for a, b in zip(samples, samples[1:])]
    bends = sum(abs(wrap(b - a)) for a, b in zip(bearings, bearings[1:])) / max(marks[-1], 1.0)
    twist = "low" if bends < 12.0 else "medium" if bends < 30.0 else "high"
    return headings, twist


def leg_surface(graph, path, coords, fallback):
    tagged, dirt_km = 0.0, 0.0
    total = 0.0
    for a, b in zip(path, path[1:]):
        length = distance_km(coords[a], coords[b])
        total += length
        dirt = next((flag for node, _, flag in graph[a] if node == b), None)
        if dirt is not None:
            tagged += length
            dirt_km += length if dirt else 0.0
    if tagged < total * 0.3:
        return fallback
    return "dirt" if dirt_km > tagged * 0.5 else "tar"


def previous_surface(shape, km):
    for section in shape.get("sections", []):
        if km < section[1]:
            return section[3]
    return "tar"


def load_waypoints(path):
    if not path.exists():
        return {}
    data = json.loads(path.read_text(encoding="utf-8"))
    return {key: value for key, value in data.items() if not key.startswith("_")}


def waypoint_candidates(point, coords, network_nodes):
    nearest = min(network_nodes, key=lambda n: distance_km(coords[n], point))
    return [nearest] if distance_km(coords[nearest], point) <= MAX_SNAP_KM else []


def find_anchors(cities, places, coords, network_nodes, report, waypoints=None):
    anchors = []
    for name, km in cities:
        if waypoints is not None:
            if name not in waypoints:
                continue
            candidates = waypoint_candidates(tuple(waypoints[name]), coords, network_nodes)
            if not candidates:
                report.append(f"- point de passage trop éloigné de la route : {name}")
                if not anchors or (name, km) == cities[-1]:
                    return None
                continue
            anchors.append((km, candidates[0]))
            continue
        candidates = snap_candidates(name, places, coords, network_nodes)
        if not candidates:
            report.append(f"- ville introuvable près d'une RN : {name}")
            if not anchors or (name, km) == cities[-1]:
                return None
            continue
        if anchors:
            before = coords[anchors[-1][1]]
            expected = km - anchors[-1][0]
            node = min(candidates, key=lambda n: abs(distance_km(before, coords[n]) - expected * 0.8))
        else:
            node = candidates[0]
        anchors.append((km, node))
    return anchors


def try_chain(anchors, graph, coords, shape, report):
    headings, sections, geometry, real_total = [], [], [], 0.0
    for index, ((km_from, start), (km_to, goal)) in enumerate(zip(anchors, anchors[1:])):
        last = index + 1 == len(anchors) - 1
        first_drop = index + 1 if not last else None
        path = shortest_path(graph, start, goal)
        if path is None or len(path) < 2:
            report.append(f"- aucun itinéraire entre les km {km_from:g} et {km_to:g}")
            return None, first_drop if first_drop is not None else (index if index > 0 else None)
        points = [coords[n] for n in path]
        real = path_length(points)
        real_total += real
        ratio = real / (km_to - km_from)
        if not 0.4 <= ratio <= 2.5:
            report.append(f"- tronçon km {km_from:g}-{km_to:g} incohérent : {real:.0f} km réels (x{ratio:.2f})")
            if first_drop is not None:
                return None, first_drop
            if index > 0:
                return None, index
            return None, None
        if not 0.8 <= ratio <= 1.25:
            report.append(f"- à vérifier, km {km_from:g}-{km_to:g} : {real:.0f} km réels pour {km_to - km_from:g} km de jeu")
        leg_headings, twist = leg_shape(points, km_from, km_to)
        headings += leg_headings
        surface = leg_surface(graph, path, coords, previous_surface(shape, (km_from + km_to) * 0.5))
        sections.append([km_from, km_to, twist, surface])
        geometry += points if not geometry else points[1:]
    report.append(f"- {real_total:.0f} km réels pour {anchors[-1][0]:g} km de jeu")
    return ({"headings": headings, "sections": sections, "cities": [km for km, _ in anchors]}, geometry), None


def build_circuit(cities, places, coords, graph, network_nodes, shape, report, waypoints=None):
    anchors = find_anchors(cities, places, coords, network_nodes, report, waypoints)
    if anchors is None or len(anchors) < 2:
        return None
    while len(anchors) >= 2:
        built, bad = try_chain(anchors, graph, coords, shape, report)
        if built is not None:
            return built
        if bad is None or bad <= 0 or bad >= len(anchors) - 1:
            return None
        report.append(f"- étape retirée du tracé : km {anchors[bad][0]:g} (point trop éloigné de la route)")
        del anchors[bad]
    return None


def write_json(path, data):
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    temporary.replace(path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("extract")
    parser.add_argument("--godot", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[1])
    arguments = parser.parse_args()
    coords, graph, roads, places = read_data(arguments.extract)
    if not roads:
        sys.exit("Aucune route RN trouvée dans l'extrait")
    network_nodes = [node for ways in roads.values() for way in ways for node in way]
    network_nodes = list(dict.fromkeys(network_nodes))
    global WAYPOINTS
    WAYPOINTS = load_waypoints(arguments.godot / "tools/waypoints.json")
    circuits = read_circuits(arguments.godot / "scripts/domain/game_data.gd")
    if not circuits:
        sys.exit("Aucun circuit lu dans game_data.gd")
    shapes_path = arguments.godot / "data/road_shapes.json"
    shapes = json.loads(shapes_path.read_text(encoding="utf-8"))
    report, paths = [f"## RN extraites : {len(roads)}"], {}
    for circuit_id, cities in circuits.items():
        report.append(f"\n### {circuit_id}")
        built = build_circuit(cities, places, coords, graph, network_nodes, shapes["circuits"].get(circuit_id, {}), report, WAYPOINTS.get(circuit_id))
        if built is None:
            report.append("- tracé précédent conservé")
            continue
        shapes["circuits"][circuit_id], geometry = built
        paths[circuit_id] = rounded(simplify(geometry, 0.15))
    network = {
        ref: [rounded(simplify([coords[n] for n in chain], 0.25)) for chain in join_chains(ways)]
        for ref, ways in sorted(roads.items(), key=lambda item: (int(re.sub(r"\D", "", item[0])), item[0]))
    }
    write_json(arguments.godot / "data/rn_network.json", {
        "attribution": ATTRIBUTION,
        "source": "https://download.geofabrik.de/africa/madagascar/",
        "extracted": datetime.date.today().isoformat(),
        "roads": network,
        "circuits": paths,
    })
    if paths:
        shapes["sources"] = [f"Tracés et surfaces : {ATTRIBUTION}, extrait Geofabrik", "Circuits non recalculés : tracés précédents (Natural Earth)"]
        write_json(shapes_path, shapes)
    text = "\n".join(report)
    print(text)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
            summary.write(text + "\n")
    if not paths:
        sys.exit("Aucun circuit recalculé")


if __name__ == "__main__":
    main()
