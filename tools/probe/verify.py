import json,sys,hashlib,pathlib
d=pathlib.Path(sys.argv[1]); tag=sys.argv[2]
idx=json.load(open(d/'local.json')) if (d/'local.json').exists() else {}
lists={n:json.load(open(d/n)) for n in('manifest.json','manifest-2.json') if (d/n).exists()}
files={str(p.relative_to(d)):hashlib.sha256(p.read_bytes()).hexdigest()[:16] for p in d.rglob('*.opus')}
print('PROBE',tag,'files',len(files),'index',len(idx),'lists',list(lists),'part files',len(list(d.rglob('*.part'))),'on disk not in index',len(set(files)-set(idx)),'index but gone',len(set(idx)-set(files)),'damaged',sum(files[k]!=idx[k] for k in files if k in idx))
for n,m in lists.items():
    f=m['files']; bn=[k for k in files if k.startswith('bn/')]; ot=[k for k in files if not k.startswith('bn/')]
    print('PROBE',tag,n,'bn right take',sum(k in f and f[k][1]==files[k] for k in bn),'of',len(bn),'| other right',sum(k in f and f[k][1]==files[k] for k in ot),'of',len(ot))
