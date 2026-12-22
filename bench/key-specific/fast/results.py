import json,csv,statistics as st
from pathlib import Path
for f in ['Osaka','Bogota']:
 r=json.load(open('fast/logs/'+f+'.json'))
 old=json.load(open('logs/'+f+'.json'))
 z=json.load(open('storedDFX.json'))
 assert len(r)==len(old)==len(z)==100
 for i,(a,b,c) in enumerate(zip(r,old,z)):
  assert a['count']==b['count']==c['count']==i and a['DFExec']==b['DFExec'] and a['Dinstall']==b['Dinstall']
  if f=='Osaka': assert a['DFXReceipt']==c['receipt'] and a['DFXExec']==c['execution']
  assert a['reuseExec']-a['DFXExec']==174
  a['saved']=a['DFExec']-a['DFXExec']
 with open('fast/logs/'+f+'.csv','w') as stream:
  w=csv.DictWriter(stream,fieldnames=r[0],lineterminator="\n");w.writeheader();w.writerows(r)
 for key in ['DFExec','reuseExec','DFXExec','saved','DFXReceipt','Dinstall']:
  v=[a[key] for a in r]; print(f,key,st.mean(v),min(v),max(v),sum(x<484000 for x in v))
