"""Offline inspection of this specific reviewed encrypted backup, without extracting data to disk."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import subprocess
import zipfile

EXPECTED = "ad1104317ac06c7d2dbbe6f3ade03283a219bd512e1080a545949602f218e8fa"
PROJECT = "cizvigmaxcycxqfdrcoi"

def check(condition, message):
    if not condition:
        raise SystemExit(message)

def verified_payload(archive, key, age):
    ciphertext = archive.read_bytes()
    checksum = archive.with_suffix(archive.suffix + ".sha256").read_text(encoding="ascii").split()
    check(checksum == [EXPECTED, archive.name], "Unexpected checksum receipt")
    check(hashlib.sha256(ciphertext).hexdigest() == EXPECTED, "Unexpected encrypted archive")
    result = subprocess.run([age, "-d", "-i", key], input=ciphertext,
                            capture_output=True, timeout=90)
    check(result.returncode == 0, "Decryption failed")
    with zipfile.ZipFile(io.BytesIO(result.stdout)) as bundle:
        check(bundle.testzip() is None, "ZIP integrity failure")
        manifest = json.loads(bundle.read("inventory.json"))
        check(manifest["project"] == PROJECT, "Incorrect project")
        check(set(manifest["sha256"]) == {"roles.sql","schema.sql","data.sql","review.zip"},
              "Unexpected inventory")
        for name, expected in manifest["sha256"].items():
            check(hashlib.sha256(bundle.read(name)).hexdigest() == expected,
                  "Internal hash mismatch")
    return result.stdout

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("identity", type=Path)
    parser.add_argument("--age", default="age")
    args = parser.parse_args()
    verified_payload(args.archive, args.identity, args.age)
    print("Verified ciphertext, portable decryption, project and all internal file checksums.")
