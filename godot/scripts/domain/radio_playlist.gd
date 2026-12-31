class_name RadioPlaylist
extends RefCounted

const MAX_SONGS := 10

var _songs: Array = []


func songs() -> Array:
	return _songs.duplicate(true)


func count() -> int:
	return _songs.size()


func is_full() -> bool:
	return _songs.size() >= MAX_SONGS


func title_at(index: int) -> String:
	if index < 0 or index >= _songs.size():
		return ""
	return String(_songs[index]["title"])


func path_at(index: int) -> String:
	if index < 0 or index >= _songs.size():
		return ""
	return String(_songs[index]["path"])


func add(title: String, path: String) -> bool:
	if is_full() or title.strip_edges().is_empty() or path.is_empty():
		return false
	_songs.append({"title": title.strip_edges(), "path": path})
	return true


func replace(index: int, title: String, path: String) -> bool:
	if index < 0 or index >= _songs.size() or title.strip_edges().is_empty() or path.is_empty():
		return false
	_songs[index] = {"title": title.strip_edges(), "path": path}
	return true


func remove(index: int) -> bool:
	if index < 0 or index >= _songs.size():
		return false
	_songs.remove_at(index)
	return true


func load_from(entries: Array) -> void:
	_songs.clear()
	for entry in entries:
		if entry is Dictionary and add(String(entry.get("title", "")), String(entry.get("path", ""))):
			continue
		if _songs.size() >= MAX_SONGS:
			break
