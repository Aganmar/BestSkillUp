"""Step 3: apply browser.js __bsuFn5 output (in a file) to Tools/data/<profession>.json.
    python3 Tools/whcheck/apply.py <profession> <file>
Updates output amounts, colours, category, learn level and sources; lists recipes whose name or reagents
changed (fetch those with __bsuNew, then apply_reagents.py) and new recipes. Logs to $WHCHECK_LOG/changes_<prof>.json."""
import json, sys, os
def fnv(s):
    h=0x811c9dc5; b=s.encode('utf-16-le')
    for i in range(0,len(b),2):
        h^= b[i]|(b[i+1]<<8); h=(h*0x01000193)&0xffffffff
    return format(h,'08x')
prof=sys.argv[1]; cand=open(sys.argv[2]).read().strip()
if ' cand=' in cand: cand=cand.split(' cand=')[1]
p=os.path.join(os.path.dirname(__file__),'..','data',prof+'.json')
d=json.load(open(p,encoding='utf-8')); rows=list(d['professions'].values())[0]['recipes']; rs={r[0]:r for r in rows}
changed={}; fetch=[]; new=[]
for c in cand.split(','):
    if not c: continue
    i,nh,cr,col,cat,learn,rh,src=c.split(':'); i=int(i)
    cr=[int(x) for x in cr.split('.')]; col=[int(x) for x in col.split('.')]
    cat=int(cat) if cat else None; learn=int(learn) if learn else None; src=[int(x) for x in src.split('.') if x]
    if i not in rs: new.append(i); continue
    r=rs[i]; before=json.dumps(r)
    what=[]
    if [r[2],r[3],r[4]]!=cr: what.append(f"makes {r[2]}x{r[3]}-{r[4]} -> {cr}"); r[2],r[3],r[4]=cr
    if r[5]!=col: what.append(f"colours {r[5]} -> {col}"); r[5]=col
    if cat is not None and r[6]!=cat: what.append(f"cat {r[6]}->{cat}"); r[6]=cat
    if learn is not None and r[7]!=learn: what.append(f"learn {r[7]}->{learn}"); r[7]=learn
    if r[9]!=src: what.append(f"source {r[9]}->{src}"); r[9]=src
    if fnv(r[1])[:4]!=nh: fetch.append(i); what.append("NAME")
    if fnv(json.dumps(r[8],separators=(',',':')))[:4]!=rh: fetch.append(i); what.append("REAGENTS")
    if what: changed[i]=(r[1],what)
json.dump(d,open(p,'w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
log=os.path.join(os.environ.get('WHCHECK_LOG','/tmp'),'changes_'+prof+'.json')
old=json.load(open(log)) if os.path.exists(log) else {}
old.update({str(k):v for k,v in changed.items()}); json.dump(old,open(log,'w'),indent=0)
from collections import Counter
kinds=Counter(w.split(' ')[0] for _,ws in changed.values() for w in ws)
print(prof, 'changed', len(changed), dict(kinds), 'fetch', sorted(set(fetch)), 'new', new)
