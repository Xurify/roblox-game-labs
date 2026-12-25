import json
D=json.dumps(json.load(open('data.json')),separators=(',',':'))
open('site/index.html','w',encoding='utf8').write('''<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Bus kids who's who</title>
<meta name="claude:search" content="Who's who of the school kids in The Bus Game: every kid by family with a picture, name, animal, house number, house color, home and that family's drawing style. Illustrated character list with search and animal filters.">
<meta name="viewport" content="width=device-width,initial-scale=1"><link rel="preconnect" href="https://fonts.googleapis.com"><link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600&family=Nunito:wght@500;700&display=swap" rel="stylesheet">
<style>
:root{color-scheme:light dark;--bg:light-dark(#fffdf7,#1d2a33);--ink:light-dark(#2b2a33,#f6efe0);--soft:light-dark(#62606c,#b9c2c6);--card:light-dark(#f8e9c9,#e9d8b4);--sun:light-dark(#f7c548,#c98f1d)}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}body{margin:0;background:var(--bg);color:var(--ink);font:500 16px/1.5 Nunito,system-ui,sans-serif;overflow-x:clip}
img{max-width:100%;height:auto;display:block}h1,h2,h3{font-family:Fredoka,Nunito,sans-serif;font-weight:600;line-height:1.08;margin:0}
header{background:var(--sun);color:#2b2a33;padding:32px max(5vw,16px) 0;text-align:center}h1{font-size:clamp(32px,5vw,52px)}header p{margin:8px auto 0;max-width:56ch}header img{margin:12px auto 0;width:100%;max-width:1240px}
.bar{position:sticky;top:0;z-index:2;background:var(--bg);padding:12px max(5vw,16px);display:flex;flex-wrap:wrap;gap:8px;justify-content:center}
input,button{font:inherit;font-size:16px;min-height:44px;border-radius:22px;border:2px solid var(--ink);background:transparent;color:inherit;padding:0 16px}input{flex:1 1 200px;max-width:280px}button{cursor:pointer}button[aria-pressed=true]{background:var(--ink);color:var(--bg)}:focus-visible{outline:3px solid #2f7fb5;outline-offset:2px}
main{max-width:1240px;margin:auto;padding:16px max(2vw,16px) 64px}section{padding:32px 0;border-bottom:2px solid color-mix(in srgb,var(--ink) 14%,transparent)}
.head{display:flex;align-items:center;gap:16px;margin-bottom:16px}.no{flex:none;width:64px;height:64px;border-radius:14px;display:grid;place-items:center;font:600 28px Fredoka,sans-serif}h2{font-size:28px}.head p,.kid p{margin:2px 0 0;color:var(--soft)}
.row{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,150px),1fr));gap:20px 16px}.kid img,.none{width:100%;aspect-ratio:69/84;border-radius:18px;background:var(--card)}.none{display:grid;place-items:center;color:#62543a;padding:12px;text-align:center;background:none;border:2px dashed var(--soft);color:var(--soft)}
.kid h3{font-size:20px;margin-top:10px}.kid p{font-size:15px;line-height:1.35}.art{grid-column:span 2}.art img{border-radius:10px;width:100%}.art p{font-size:15px;color:var(--soft);margin:8px 0 0}
@media(max-width:480px){.row{grid-template-columns:1fr 1fr}.bar{flex-wrap:nowrap;overflow-x:auto;justify-content:flex-start}.bar button{flex:none}input{flex:none;width:150px}}#empty{padding:48px 0;text-align:center}
</style></head><body><header><h1>Who's who on the bus</h1><p id="sum"></p><img src="class.webp" width="2400" height="900" alt="All kids who have a model, in three rows"></header>
<div class="bar"><input id="q" type="search" placeholder="Nika" aria-label="Find a name or family"><span id="f" style="display:contents"></span></div><main id="m"></main>
<script>{const D='''+D+''';const $=i=>document.getElementById(i),up=s=>s[0].toUpperCase()+s.slice(1);let kind='';
const all=D.flatMap(d=>d.kids),kinds=[...new Set(all.map(k=>k.kind))].sort();
$('sum').textContent=`${all.length} kids from ${D.length} homes. ${all.filter(k=>k.pic).length} have a model. The cats, frogs, mice and owls are not built yet.`;
const dark=c=>{const n=parseInt(c.slice(1),16);return (n>>16)*.3+(n>>8&255)*.59+(n&255)*.11<140};
const draw=()=>{const q=$('q').value.trim().toLowerCase();$('m').innerHTML=D.map(d=>{const fam=d.name.toLowerCase().includes(q),ks=d.kids.filter(k=>(!kind||k.kind==kind)&&(fam||k.name.toLowerCase().includes(q)));if(!ks.length)return'';
return `<section><div class="head"><div class="no" style="background:${d.c};color:${dark(d.c)?'#fff':'#2b2a33'}">${d.n}</div><div><h2>${d.name}</h2><p>${d.place}${d.wet&&d.place!='Under water'?', under water':''}</p></div></div><div class="row">${ks.map(k=>`<div class="kid">${k.pic?`<img loading="lazy" src="kids/${k.id}.webp" width="345" height="420" alt="${k.name}, ${k.kind}">`:'<div class="none">No model yet</div>'}<h3>${k.name}</h3><p>${up(k.kind)}${k.note?'. '+k.note:''}</p></div>`).join('')}${d.draw?`<div class="art"><img loading="lazy" src="drawings/${d.draw}.jpg" width="332" height="292" alt="A drawing by the ${d.name}"><p>How they draw: ${d.cap}</p></div>`:''}</div></section>`}).join('')||'<p id="empty">No kid found.</p>'};
$('f').innerHTML=['',...kinds].map(k=>`<button data-k="${k}" aria-pressed="${!k}">${k?up(k):'All'}</button>`).join('');
$('f').onclick=e=>{const b=e.target.closest('button');if(!b)return;kind=b.dataset.k;for(const x of $('f').children)x.setAttribute('aria-pressed',x==b);draw()};$('q').oninput=draw;draw()}</script></body></html>''')
