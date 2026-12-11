"""Step 4: apply reagent lists "spellID=itemxqty.itemxqty,..." (from __bsuNew rows) to Tools/data/<profession>.json.
    python3 Tools/whcheck/apply_reagents.py <profession> <file>
Prints item IDs the export has no data for (add them from __bsuNew's items before running gen_data)."""
import json, sys, os
prof=sys.argv[1]; s=open(sys.argv[2]).read().strip()
p=os.path.join(os.path.dirname(__file__),'..','data',prof+'.json')
d=json.load(open(p,encoding='utf-8')); rs={r[0]:r for r in list(d['professions'].values())[0]['recipes']}
log=os.path.join(os.environ.get('WHCHECK_LOG','/tmp'),'changes_'+prof+'.json'); ch=json.load(open(log))
missing=set()
for part in s.split(','):
    i,reag=part.split('='); i=int(i)
    new=[[int(a),int(b)] for a,b in (x.split('x') for x in reag.split('.'))]
    old=rs[i][8]
    if old!=new:
        o={a:b for a,b in old}; n={a:b for a,b in new}
        diff=[]
        for k in sorted(set(o)|set(n)):
            if o.get(k)!=n.get(k): diff.append(f"{d['items'].get(str(k),['#'+str(k)])[0]} {o.get(k,0)}->{n.get(k,0)}")
        ch[str(i)][1]=[w for w in ch[str(i)][1] if w!='REAGENTS']+['reagents: '+'; '.join(diff)]
    rs[i][8]=new
    for a,_ in new:
        if str(a) not in d['items']: missing.add(a)
json.dump(d,open(p,'w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
json.dump(ch,open(log,'w'),indent=0)
print('missing items:', sorted(missing))
