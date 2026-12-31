# Main d’Or · Independent recovery checkpoint

31 December 2026 · cizvigmaxcycxqfdrcoi · Before demonstration corrections

This supersedes the local-only backup status in the earlier delivery report. Google Drive is the approved independent destination. The earlier Windows-bound snapshot remains supplemental. No external disk is required.

## Receipt

- Folder MainDor_Private_Backups in private My Drive. The folder and each uploaded file had exactly one user permission, owner. No sharing operation was performed.
- Archive `MainDor-20261231T141831Z.zip.age`, 133415 bytes, and its .sha256 sidecar. No other file was uploaded.
- SHA-256 `ad1104317ac06c7d2dbbe6f3ade03283a219bd512e1080a545949602f218e8fa`
- The local ciphertext and both files fetched separately from Drive matched. The age private identity is separate from the archive. Store a copy in an independent secure vault. Do not add it to Drive or the project.

## Contents and restore

The Supabase CLI role, schema and COPY-data exports were streamed into a ZIP in memory with the verified pre-change release metadata and inventory. The ZIP was encrypted with age 1.4.0. The key is portable, without a Windows DPAPI dependency. The database held 5 Auth users, 5 Auth identities, 5 profiles, 1 administrator, 3 boutiques, 4 products and 4 categories. Both private Storage buckets were included. Storage had zero uploaded objects. Seven external URLs are recorded in the data. External web assets themselves are not contained in this backup. Hosted configuration such as SMTP, provider secrets, infrastructure keys and dashboard configuration is outside the database backup.

To verify on another trusted host, install age and Python, download the two Drive files and supply a protected identity file separately. Run `python database/release/verify_portable.py ARCHIVE_PATH IDENTITY_PATH`. The helper verifies the pinned ciphertext, decryption and internal hashes in memory. Do not print SQL or run a plain extraction into a synchronized folder.

The downloaded copy was restored on the isolated F: engine in a separate PostgreSQL 17.12 container with no network and memory-only database storage. The dedicated scratch database used template0, a supabase_realtime publication, extensions and vault schemas and the same-version managed Auth and Storage definitions from the exam stack without its application-specific policies or signup trigger. The existing exam data was never copied or overwritten. Restore managed definitions before application schema. Restore the custom auth.users trigger and five original storage.objects policies from the embedded review.zip metadata because the standard application schema dump omits them. Use the PostgreSQL role export first, load data under temporary transaction-local replica mode in the isolated target, return to origin and verify all references. Use a compatible Supabase platform for built-in roles, extensions and managed services. Never apply bootstrap SQL to the hosted project.

All eight populated COPY sets matched exported rows exactly and all 36 empty sets were empty. All foreign keys resolved. The restored catalog had 11 RLS-enabled business tables, 41 constraints, 37 policies, 16 public functions and 13 application triggers. The temporary private-data container was stopped and removed. This was a database recovery rehearsal. It did not send real-user email or exercise real credentials.

## Release hold

Obtain confirmation that the private recovery key is recoverable outside the original PC. Then check for source drift, including affected identifiers and existing bindings, before writes. Recapture and verify a new encrypted backup if any data or definitions changed. The original approval preserves current account roles, administrator access and all existing shop, product and category identifiers. Only the reviewed correction and three migrations are in scope. Keep MCP read-only and no Git publication before review.
