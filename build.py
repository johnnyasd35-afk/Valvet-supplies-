from pathlib import Path
import json,base64,csv
p=Path(__file__).resolve().parent
ui={x:{} for x in ('en','ar','es')}
for line in (p/'ui.txt').read_text().splitlines():
 k,*vals=line.split('|'); assert len(vals)==3,(k,vals)
 for lang,v in zip(ui,vals):ui[lang][k]=v
s=(p/'template.html').read_text()+(p/'app.js').read_text()
for token,file in [('__COVER__','cover.webp'),('__LOGO__','logo.webp')]:
 s=s.replace(token,'data:image/webp;base64,'+base64.b64encode((p.parent/file).read_bytes()).decode())
raw=json.loads((p/'photo_map.json').read_text())
assert len(raw)==191 and all(x['file'] for x in raw.values())
images={x['file']:'data:image/webp;base64,'+base64.b64encode((p/'assets'/x['file']).read_bytes()).decode() for x in raw.values()}
data={x['sku']:{k:x[k] for k in ['kind','source','page','file']} for x in raw.values()}
s=s.replace('__CATALOG__',(p/'catalog.json').read_text()).replace('__UI__',json.dumps(ui,ensure_ascii=False)).replace('__PHOTO_MAP__',json.dumps(data,ensure_ascii=False)).replace('__PHOTO_FILES__',json.dumps(images))
(p/'index.html').write_text(s)
cat=json.loads((p/'catalog.json').read_text())
with (p/'PHOTO_MANIFEST_V14.csv').open('w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f); w.writerow(['Velvet SKU','Velvet description','Match status','Source supplier','Supplier listing name','Supplier page','Original photo URL','Pack/size/variant notes','Embedded file','Usage permission'])
 for i,row in enumerate(cat,1):
  r=raw[str(i)];w.writerow([row['sku'],row['name']['en'],r['kind'],r['source'],r['title'],r['page'],r['image'],r['note'],r['file'],'Customer confirmed supplier-reuse authorization'])
print(len(images),'unique photos',len(data),'SKU mapping entries',len(s),'HTML characters')
