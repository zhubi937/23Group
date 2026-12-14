"""Structural release check. This is not a complete personal-information detector."""
from pathlib import Path
from zipfile import ZipFile
import io,json,sys
p=Path(sys.argv[1])
report={'buildMode':None,'debug':None,'bundleName':None,'versionCode':None,'privateFileCount':0,'localUserPathCount':0,'previewMarkerCount':0,'nativeLibraries':[],'submissionReady':False}
with ZipFile(p) as app:
 assert app.testzip() is None
 for name in app.namelist():
  if not name.endswith('.hap'):continue
  with ZipFile(io.BytesIO(app.read(name))) as hap:
   assert hap.testzip() is None
   m=json.loads(hap.read('module.json'));a=m['app']
   for key in ['buildMode','debug','bundleName','versionCode']:report[key]=a.get(key)
   for item in hap.namelist():
    if item.endswith(('.db','.rdb','.sqlite','.sqlite3','.p12','.pfx','.p7b','.key','.keystore','.log')):report['privateFileCount']+=1
    data=hap.read(item).lower()
    report['localUserPathCount']+=data.count(b'c:/users/')+data.count(b'c:\\users\\')
    report['previewMarkerCount']+=data.count(b'com.jietuchengshi.storepreview')+data.count(b'private screenshot fixture')
    if item.endswith('.so'):report['nativeLibraries'].append(item)
assert report['buildMode']=='release' and report['debug'] is False, 'Not a Release package'
assert report['privateFileCount']==report['localUserPathCount']==report['previewMarkerCount']==0, 'Package contains excluded data or paths'
report['note']='Structural checks passed. Signing, operator/filing/privacy UI and device/review requirements still need separate completion; this does not certify approval.'
print(json.dumps(report,ensure_ascii=False,indent=2))
