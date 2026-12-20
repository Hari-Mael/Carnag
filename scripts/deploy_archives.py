#!/usr/bin/env python3
import argparse
import filecmp
import shutil
import stat
import subprocess
import sys
import tempfile
import zipfile
from datetime import datetime
from pathlib import Path, PurePosixPath

EXCLUDED_TOP_LEVEL = {".git", ".github"}
EXCLUDED_PARTS = {".git", ".github", "__pycache__", ".pytest_cache"}
BACKUP_DIRNAME = ".carnag-backups"
PROCESSED_DIRNAME = "archives/processed"


def fail(message):
    sys.exit(f"ERREUR : {message}")


def validate_archive(archive):
    with zipfile.ZipFile(archive) as bundle:
        roots = set()
        for entry in bundle.infolist():
            path = PurePosixPath(entry.filename)
            if path.is_absolute() or ".." in path.parts:
                fail(f"{archive.name} : chemin dangereux : {entry.filename}")
            if stat.S_ISLNK(entry.external_attr >> 16):
                fail(f"{archive.name} : lien symbolique refusé : {entry.filename}")
            if path.parts:
                roots.add(path.parts[0])
        if len(roots) != 1:
            fail(f"{archive.name} : un seul dossier racine attendu, trouvé {sorted(roots)}")
        return roots.pop()


def extract_payload(archive, root, staging):
    with zipfile.ZipFile(archive) as bundle:
        for entry in bundle.infolist():
            path = PurePosixPath(entry.filename)
            if not path.parts or path.parts[0] != root or entry.is_dir():
                continue
            relative = PurePosixPath(*path.parts[1:])
            if not relative.parts:
                continue
            if set(relative.parts) & EXCLUDED_PARTS or relative.parts[0] in EXCLUDED_TOP_LEVEL:
                print(f"  ignoré (non déployé) : {relative}")
                continue
            target = staging / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            with bundle.open(entry) as source, open(target, "wb") as destination:
                shutil.copyfileobj(source, destination)


def git_is_dirty(repo):
    result = subprocess.run(["git", "-C", str(repo), "status", "--porcelain"], capture_output=True, text=True)
    if result.returncode != 0:
        return None
    return bool(result.stdout.strip())


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], check=True, capture_output=True, text=True).stdout


def main():
    parser = argparse.ArgumentParser(description="Déploie des archives Carnag dans le dépôt sans perte de fichiers.")
    parser.add_argument("archives", nargs="*", type=Path, help="archives .zip à déployer (défaut : tous les .zip à la racine du dépôt)")
    parser.add_argument("--repo", type=Path, default=Path.cwd(), help="racine du dépôt Carnag")
    parser.add_argument("--apply", action="store_true", help="écrit réellement les fichiers (sinon simulation)")
    parser.add_argument("--allow-dirty", action="store_true", help="autorise l'application sur un dépôt avec des modifications non commitées")
    parser.add_argument("--test", action="store_true", help="lance les tests backend après application")
    parser.add_argument("--commit", metavar="MESSAGE", help="git add + commit après application")
    parser.add_argument("--consume", action="store_true", help="déplace les archives déployées dans archives/processed/ après succès (évite de les rejouer)")
    args = parser.parse_args()

    repo = args.repo.resolve()
    if not (repo / "MadagascarTaxiBrousseGame.cs").exists() or not (repo / "back-end").is_dir():
        fail(f"{repo} ne ressemble pas à la racine du dépôt Carnag")
    if args.commit and not args.apply:
        fail("--commit nécessite --apply")

    archives = [p.resolve() for p in args.archives] if args.archives else sorted(repo.glob("*.zip"))
    if not archives:
        print("Aucune archive .zip à la racine : rien à déployer.")
        return
    for archive in archives:
        if not archive.is_file() or archive.suffix.lower() != ".zip":
            fail(f"archive .zip introuvable : {archive}")

    dirty = git_is_dirty(repo)
    if args.apply and dirty and not args.allow_dirty:
        fail("le dépôt a des modifications non commitées. Committez-les d'abord, ou relancez avec --allow-dirty (les anciennes versions seront sauvegardées).")

    backup_root = repo / BACKUP_DIRNAME / datetime.now().strftime("%Y%m%d-%H%M%S")
    written_by = {}
    to_write = []
    backups = []

    with tempfile.TemporaryDirectory() as tmp:
        for archive in archives:
            root = validate_archive(archive)
            staging = Path(tmp) / archive.stem
            staging.mkdir()
            extract_payload(archive, root, staging)
            print(f"\n{archive.name} (racine : {root})")
            for source in sorted(p for p in staging.rglob("*") if p.is_file()):
                relative = source.relative_to(staging)
                key = str(relative)
                if key in written_by:
                    if not filecmp.cmp(source, written_by[key][1], shallow=False):
                        fail(f"conflit : {key} présent dans {written_by[key][0]} et {archive.name} avec un contenu différent")
                    continue
                destination = repo / relative
                if destination.exists() and filecmp.cmp(source, destination, shallow=False):
                    status = "inchangé"
                elif destination.exists():
                    status = "modifié"
                    backups.append((destination, backup_root / relative))
                else:
                    status = "nouveau"
                print(f"  {status:9} {relative}")
                written_by[key] = (archive.name, source)
                if status != "inchangé":
                    to_write.append((source, destination))

        print(f"\nTotal : {len(to_write)} fichier(s) à écrire, {len(backups)} sauvegarde(s) nécessaire(s).")
        if not args.apply:
            print("Simulation uniquement. Relancez avec --apply pour écrire les fichiers.")
            return

        for destination, backup_path in backups:
            backup_path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(destination, backup_path)
        for source, destination in to_write:
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, destination)

    if backups:
        print(f"Anciennes versions sauvegardées dans : {backup_root.relative_to(repo)}")
    print(f"Appliqué : {len(to_write)} fichier(s). Les archives n'ont pas été supprimées.")

    if args.test:
        result = subprocess.run([sys.executable, "-m", "pytest", "back-end/tests", "-q"], cwd=repo)
        if result.returncode != 0:
            fail("les tests backend échouent, archives non consommées")

    if args.consume:
        processed_dir = repo / PROCESSED_DIRNAME
        processed_dir.mkdir(parents=True, exist_ok=True)
        stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
        for archive in archives:
            if archive.parent != repo:
                fail(f"--consume refusé : {archive} n'est pas à la racine du dépôt")
            shutil.move(str(archive), str(processed_dir / f"{stamp}-{archive.name}"))
            print(f"Archive déplacée : {PROCESSED_DIRNAME}/{stamp}-{archive.name}")

    if args.commit:
        git(repo, "add", "-A")
        subprocess.run(["git", "-C", str(repo), "reset", "-q", "--", BACKUP_DIRNAME], capture_output=True)
        if not git(repo, "diff", "--cached", "--name-only").strip():
            print("Rien à committer.")
            return
        result = subprocess.run(["git", "-C", str(repo), "commit", "-m", args.commit], capture_output=True, text=True)
        if result.returncode != 0:
            fail(f"commit impossible (git config user.name / user.email ?) : {result.stderr.strip()}")
        print("Commit créé. Pensez à git push.")


if __name__ == "__main__":
    main()
