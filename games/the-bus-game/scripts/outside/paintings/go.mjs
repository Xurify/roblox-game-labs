import {createRequire} from 'module';import fs from 'fs';import path from 'path';
const pw=createRequire('C:/Users/Stream/.agents/scripts/x.mjs')('C:/Users/Stream/.agents/scripts/node_modules/playwright');
const ms=path.join(process.env.USERPROFILE,'AppData/Local/ms-playwright');let exe;for(const d of fs.readdirSync(ms).filter(d=>d.startsWith('chromium-')).sort().reverse())for(const s of['chrome-win64/chrome.exe','chrome-win/chrome.exe']){const e=path.join(ms,d,s);if(!exe&&fs.existsSync(e))exe=e}
const dir=path.dirname(process.argv[1]).replace(/\\/g,'/');const all='wheels,boat,dive,sky,all,quiet,storm,wreck,ways,marge,nine,boss,hedgehogs,cake,dark,asleep,class,bags,fakes,fog,wind';
const list=(process.argv[2]||all).split(',');const b=await pw.chromium.launch({executablePath:exe,args:['--allow-file-access-from-files']});
const one=async()=>{for(let s;s=list.shift();){const p=await b.newPage({viewport:{width:1024,height:1024}});p.on('pageerror',e=>console.log(s,'ERR',e.message.slice(0,200)));try{await p.goto(`file:///${dir}/paint.html?s=${s}`,{timeout:60000});await p.waitForFunction(()=>window.ready,null,{timeout:40000});const u=await p.evaluate(()=>go());fs.writeFileSync(`${dir}/raw-${s}.png`,Buffer.from(u.split(',')[1],'base64'))}catch(e){console.log(s,e.message.slice(0,160))}await p.close()}};
await Promise.all([one(),one(),one()]);await b.close();
