"""Build a review archive only. No database access or deployment."""
from pathlib import Path
from hashlib import sha256
from zipfile import ZipFile, ZIP_DEFLATED
root=Path(__file__).resolve().parents[1]
out=root/'build'/'main-dor-exam-approval.zip'
out.parent.mkdir(exist_ok=True)
files={}
for folder in ['database','docs/database']:
 for p in sorted((root/folder).rglob('*')):
  if p.suffix in {'.json','.sql','.py','.md','.png','.sh'} and p.is_file():
   files[p.relative_to(root).as_posix()]=p.read_bytes()
for rel in ['docs/api/frontend-integration.md','docs/api/database-dependencies.md',
            'docs/api/main-dor-api.postman_collection.json','docs/api/openapi.json',
            'app/lib/data/service/reviewed_contract.dart','app/lib/data/service/image_service.dart',
            'app/lib/data/repository/account_repository.dart',
            'app/lib/domain/model/account_summary.dart','app/lib/presentation/marketplace/account_cubit.dart',
            'app/lib/presentation/marketplace/feature_cubits.dart','app/tool/exam_smoke_test.dart']:
 files[rel]=(root/rel).read_bytes()
for i,name in enumerate(['001_integrity','002_orders','003_media'],1):
 files[f'candidate/supabase/migrations/2026122800000{i}_{name[4:]}.sql']=files[f'database/proposals/{name}.sql']
files['SHA256SUMS']=''.join(f'{sha256(data).hexdigest()}  {key}\n' for key,data in files.items()).encode()
with ZipFile(out,'w',ZIP_DEFLATED) as z:
 for key,data in files.items():z.writestr(key,data)
with ZipFile(out) as z:
 assert z.testzip() is None
 assert all(z.read(k)==v for k,v in files.items())
print(out.name,len(files),'verified files')
