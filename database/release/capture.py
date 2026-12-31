"""Operator-only logical backup. No push, repair, restore, link or source updates."""
import argparse
import json
import shutil
import subprocess
from datetime import datetime, timezone
from pathlib import Path
import checkpoint as cp


def physical_disk(root):
    """Reject two letters on one disk. Other media require an operator review."""
    drive = root.drive.upper()
    cp.require(len(drive) == 2 and drive[0] in "ABCDEFGHIJKLMNOPQRSTUVWXYZ" and drive[1] == ":",
               "Expected a mounted local volume")
    result = subprocess.run(
        ["powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
         f"(Get-Partition -DriveLetter {drive[0]} -ErrorAction Stop).DiskNumber"],
        capture_output=True, text=True, timeout=45)
    number = result.stdout.strip()
    cp.require(result.returncode == 0 and number.isdecimal(),
               "Cannot verify physical backup volume. Stop before exporting.")
    return int(number)


def sha(path):
    import hashlib
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def capture(primary, secondary):
    roots = [p.resolve(strict=True) for p in (primary, secondary)]
    for root in roots:
        cp.require(root.is_dir() and not root.is_relative_to(cp.ROOT),
                   "Use restricted backup directories outside the repository")
    cp.require(roots[0].drive.lower() != roots[1].drive.lower(),
               "Select a separate encrypted backup volume")
    cp.require(physical_disk(roots[0]) != physical_disk(roots[1]),
               "Both paths use one physical disk. No export was started.")
    cp.main()
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    first, second = [root / (cp.PROJECT + "-" + stamp) for root in roots]
    first.mkdir(mode=0o700)
    second.mkdir(mode=0o700)
    inventory = """select (select count(*) from public.profile) profiles,
     (select count(*) from public.profile where role='admin') admins,
     (select count(*) from public.boutique) boutiques,
     (select count(*) from public.produit) products,
     (select count(*) from public.categorie) categories,
     (select count(*) from storage.objects) objects,
     (select count(*) from storage.buckets) buckets,
     (select count(*) from public.commande) orders"""
    counts = cp.read(inventory)
    cp.require(counts[0]["objects"] == 0, "Nonempty Storage needs a separate byte export")
    for filename, options in [
        ("roles.sql", ["--role-only"]), ("schema.sql", []),
        ("data.sql", ["--data-only", "--use-copy", "-x",
                      "storage.buckets_vectors", "-x", "storage.vector_indexes"]),
    ]:
        target = first / filename
        result = subprocess.run([cp.CLI, "db", "dump", "--remote=" + cp.PROJECT,
                                 "--file", target, *options],
                                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                stderr=subprocess.DEVNULL, timeout=1800)
        cp.require(result.returncode == 0 and target.is_file() and target.stat().st_size,
                   "Backup incomplete: " + filename + ". Do not deploy.")
    cp.require(cp.read(inventory) == counts, "Inventory changed during capture")
    cp.main()
    shutil.copyfile(cp.ROOT / "build/main-dor-exam-approval.zip", first / "review.zip")
    (first / "inventory.json").write_text(json.dumps({
        "project": cp.PROJECT, "start_utc": stamp, "counts": counts[0],
        "storage": "No objects at preflight. Seven external image links require separate review.",
        "status": "Pending isolated restore and external media verification"
    }, indent=2), encoding="utf8")
    manifest = {p.name: sha(p) for p in first.iterdir()}
    (first / "checksums.json").write_text(json.dumps(manifest, indent=2), encoding="utf8")
    for file in first.iterdir():
        shutil.copyfile(file, second / file.name)
        cp.require(sha(second / file.name) == sha(file), "Secondary copy mismatch")
    print("Copies verified. Restore, media and permissions gates remain closed.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("primary", type=Path)
    parser.add_argument("secondary", type=Path)
    parser.add_argument("--approved-private-backup", action="store_true")
    args = parser.parse_args()
    cp.require(args.approved_private_backup, "Explicit private backup approval required")
    capture(args.primary, args.secondary)
