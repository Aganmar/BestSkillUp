// Step 2 of the Wowhead re-check. Paste into the Wowhead skill page's console (built-in browser), once per
// session, after setting localStorage.__bsuB2 to the output of fingerprints.py. Stores the helpers in
// localStorage so every skill page can run them.
//   eval(localStorage.__bsuFn5)('<profession>')  -> changed recipes as compact lines (feed to apply.py)
//   eval(localStorage.__bsuNew)([ids])           -> full rows + item data for those spell IDs (reagents, new recipes)
localStorage.setItem('__bsuFn5', `(function(prof){
  const fnv=s=>{let h=0x811c9dc5;for(let i=0;i<s.length;i++){h^=s.charCodeAt(i);h=Math.imul(h,0x01000193)>>>0}return h.toString(16).padStart(8,'0')};
  const want=JSON.parse(localStorage.getItem('__bsuB2'))[prof];
  const d=g_listviews.recipes.data; const B={}, R={};
  const rows=d.map(x=>{const c=x.creates||[0,0,0];return [x.id,x.name,c[0]||0,c[1]||0,c[2]||0,x.colors||[0,0,0,0],x.cat,x.learnedat,x.reagents||[],x.source||[]]}).sort((a,b)=>a[0]-b[0]);
  for(const r of rows){const k=r[0]%509;(B[k]=B[k]||[]).push(r[0]+':'+fnv(JSON.stringify(r)));(R[k]=R[k]||[]).push(r)}
  const out=[];const empty=[];
  for(let i=0;i<509;i++){if(fnv((B[i]||[]).join(',')).slice(0,2)!==want.slice(i*2,i*2+2)){if(!R[i])empty.push(i);for(const r of (R[i]||[]))out.push([r[0],fnv(r[1]).slice(0,4),r[2]+'.'+r[3]+'.'+r[4],r[5].join('.'),r[6],r[7],fnv(JSON.stringify(r[8])).slice(0,4),r[9].join('.')].join(':'))}}
  return prof+' n='+d.length+(empty.length?' emptyBuckets='+empty.join('.'):'')+' cand='+out.join(',');
})`);
localStorage.setItem('__bsuNew', `(ids=>{const d=g_listviews.recipes.data.filter(x=>ids.includes(x.id));const items={};const add=i=>{const g=g_items[i];if(g&&!items[i]){const j=g.jsonequip||{};items[i]=[g.name_enus,g.quality,j.buyprice||0,j.sellprice||0,j.avgbuyout||0]}};for(const x of d){if(x.creates)add(x.creates[0]);for(const r of x.reagents||[])add(r[0])}return JSON.stringify({rows:d.map(x=>{const c=x.creates||[0,0,0];return [x.id,x.name,c[0]||0,c[1]||0,c[2]||0,x.colors||[0,0,0,0],x.cat,x.learnedat,x.reagents||[],x.source||[]]}),items,spec:Object.fromEntries(d.filter(x=>x.specialization).map(x=>[x.id,x.specialization]))})})`);
'ok'
