"""Read-only release checkpoint. No linking, schema pull, history repair or push."""
import ast
import hashlib
import json
import os
from pathlib import Path
import subprocess
from zipfile import ZipFile

PROJECT = "cizvigmaxcycxqfdrcoi"
ARCHIVE = "aca33aa3f75ee0b000388df08bd81a670c6f0e64e14c2bf5df562c4a8868175f"
ROOT = Path(__file__).resolve().parents[2]
CLI = Path(os.environ["LOCALAPPDATA"]) / "Programs/SupabaseCLI/3.8.0/supabase.exe"


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def read(sql):
    result = subprocess.run(
        [CLI, "db", "query", "--read-only", f"--remote={PROJECT}",
         "--output-format", "json", sql],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=75,
    )
    require(result.returncode == 0, "CLI read failed. Stop and verify access.")
    return json.loads(result.stdout)["rows"]


def digest(blob):
    return hashlib.sha256(blob).hexdigest()


def main():
    archive = ROOT / "build/main-dor-exam-approval.zip"
    require(digest(archive.read_bytes()) == ARCHIVE, "Unexpected archive")
    with ZipFile(archive) as z:
        for line in z.read("SHA256SUMS").decode().splitlines():
            checksum, name = line.split("  ", 1)
            require(digest(z.read(name)) == checksum, "Archive member mismatch: " + name)
            if name.startswith("database/"):
                require(digest((ROOT / name).read_bytes()) == checksum, "Local drift: " + name)
        migrations = sorted(n for n in z.namelist() if n.startswith("candidate/supabase/migrations/"))
        proposals = sorted((ROOT / "database/proposals").glob("*.sql"))
        require(len(migrations) == len(proposals) == 3, "Unexpected migration inventory")
        for candidate, source in zip(migrations, proposals):
            require(z.read(candidate) == source.read_bytes(), "Candidate mismatch")
        # Read the frozen SQL dictionary as a literal. Never run the exporter or update its files.
        tree = ast.parse(z.read("docs/database/export.py"))
        queries = next(ast.literal_eval(n.value) for n in tree.body
                       if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") == "queries")
        require(len(queries) == 10, "Unexpected baseline")
        for name, sql in queries.items():
            actual = read(sql)
            reference = json.loads(z.read(f"docs/database/{name}.json"))
            require(actual == reference, "Metadata mismatch: " + name)
            print(name, len(actual), "match", flush=True)
        guard = Path(__file__).with_name("guard.sql").read_text(encoding="utf8")
        status = read("\n".join(line for line in guard.splitlines() if not line.startswith("--")))
        require(len(status) == 1, "Unexpected guard result")
        print(json.dumps(status[0], sort_keys=True))
        require(all(v is True for k, v in status[0].items() if k != "checked_at"),
                "Pre-correction conditions changed. Hold release.")
        print("Pre-correction baseline matches. This does not authorize deployment.")


if __name__ == "__main__":
    main()
