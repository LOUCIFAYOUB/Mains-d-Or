"""Supplemental Windows user-protected before-image, never a substitute for a full dump."""
import io
import json
import subprocess
from datetime import datetime, timezone
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import checkpoint as cp


def protect(payload):
    # Both plaintext and decrypted bytes stay in anonymous process pipes.
    script = """
    $ErrorActionPreference='Stop'
    Add-Type -AssemblyName System.Security
    $buffer = New-Object System.IO.MemoryStream
    [Console]::OpenStandardInput().CopyTo($buffer)
    $encrypted = [System.Security.Cryptography.ProtectedData]::Protect(
       $buffer.ToArray(), $null, [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
    [Console]::OpenStandardOutput().Write($encrypted,0,$encrypted.Length)
    """
    return subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", script],
                          input=payload, capture_output=True, check=True).stdout


def verify(path, payload):
    script = """
    $ErrorActionPreference='Stop'
    Add-Type -AssemblyName System.Security
    $buffer = New-Object System.IO.MemoryStream
    [Console]::OpenStandardInput().CopyTo($buffer)
    $plain = [System.Security.Cryptography.ProtectedData]::Unprotect(
      $buffer.ToArray(), $null, [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
    [Console]::OpenStandardOutput().Write($plain,0,$plain.Length)
    """
    restored = subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", script],
                              input=path.read_bytes(), capture_output=True, check=True).stdout
    cp.require(restored == payload, "Recovery byte comparison failed")
    with ZipFile(io.BytesIO(restored)) as archive:
        cp.require(archive.testzip() is None, "Invalid recovery archive")
        data = json.loads(archive.read("before.json"))
        cp.require(data["project"] == cp.PROJECT and len(data["tables"]) == 11,
                   "Unexpected backup contents")


def main():
    folder = Path("F:/MainDorPrivateBackups")
    folder.mkdir(exist_ok=True)
    cp.require(folder.resolve() == folder and not folder.is_junction()
               and not folder.is_symlink(), "Unsafe backup directory")
    package = (cp.ROOT / "build/main-dor-exam-approval.zip").read_bytes()
    cp.require(cp.digest(package) == cp.ARCHIVE, "Unexpected release archive")
    with ZipFile(io.BytesIO(package)) as release:
        tables = sorted({col["tbl"] for col in json.loads(release.read("docs/database/columns.json"))})
    cp.require(len(tables) == 11 and all(t.isidentifier() for t in tables), "Bad inventory")
    # One PostgreSQL statement, so counts, mappings and rows share one MVCC snapshot.
    fields = ",".join(
        f"'{t}', (select coalesce(jsonb_agg(to_jsonb(r) order by id),'[]') from public.{t} r)"
        for t in tables)
    filters = " or ".join(f"row_security_active('public.{t}')" for t in tables)
    rows = cp.read(f"""select now() captured_at, '{cp.PROJECT}' as project,
        jsonb_build_object({fields}) as tables,
        (select jsonb_agg(to_jsonb(b) order by id) from storage.buckets b) as buckets,
        (select count(*) from storage.objects) as objects
        where current_setting('transaction_read_only')='on' and not
        ({filters} or row_security_active('storage.objects') or row_security_active('storage.buckets'))""")
    cp.require(len(rows) == 1 and rows[0]["objects"] == 0 and len(rows[0]["buckets"]) == 2,
               "Storage inventory changed or row filters active")
    data = rows[0]["tables"]
    cp.require(len(data["boutique"]) == 3 and len(data["produit"]) == 4
               and len(data["categorie"]) == 4 and sum(r["role"] == "admin" for r in data["profile"]) == 1,
               "Demo inventory changed")
    buf = io.BytesIO()
    with ZipFile(buf, "w", ZIP_DEFLATED) as archive:
        archive.writestr("before.json", json.dumps(rows[0], ensure_ascii=False).encode())
        archive.writestr("review.zip", package)
    payload = buf.getvalue()
    target = folder / (datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ") + "-public.zip.dpapi")
    protected = protect(payload)
    cp.require(len(protected) > 0, "No protected output")
    with target.open("xb") as out:
        out.write(protected)
    verify(target, payload)
    print("Verified DPAPI before-image", target, cp.digest(protected))
    print("11 public tables, 2 buckets, 0 objects. Auth, roles and external image bytes excluded.")


if __name__ == "__main__":
    main()
