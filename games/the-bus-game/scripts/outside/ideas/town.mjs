import {createRequire} from 'module';import fs from 'fs';import path from 'path';
const pw=createRequire('C:/Users/Stream/.agents/scripts/x.mjs')('C:/Users/Stream/.agents/scripts/node_modules/playwright');
const ms=path.join(process.env.USERPROFILE,'AppData/Local/ms-playwright');let exe;for(const d of fs.readdirSync(ms).filter(d=>d.startsWith('chromium-')).sort().reverse())for(const s of['chrome-win64/chrome.exe','chrome-win/chrome.exe']){const e=path.join(ms,d,s);if(!exe&&fs.existsSync(e))exe=e}
const dir=path.dirname(process.argv[1]).replace(/\\/g,'/');
const V=JSON.parse(fs.readFileSync(dir+'/views.json','utf8'));const want=(process.argv[2]||'0,1,2,3,4').split(',');
const b=await pw.chromium.launch({executablePath:exe,args:['--allow-file-access-from-files']});
for(const s of want){const p=await b.newPage({viewport:{width:900,height:900}});p.on('pageerror',e=>console.log(s,'ERR',e.message));p.on('console',m=>m.type()=='error'&&console.log(s,m.text()));
await p.goto(`file:///${dir}/town.html?s=${s}`,{timeout:60000});await p.waitForFunction(()=>window.ready,null,{timeout:60000});
for(const k of['wide','slim','phone']){const v=V[s][k];const u=await p.evaluate(a=>{shot(...a);return document.querySelector('canvas').toDataURL('image/jpeg',.93)},v);fs.writeFileSync(`${dir}/t${s}-${k}.jpg`,Buffer.from(u.split(',')[1],'base64'))}await p.close()}
await b.close();
