import {createRequire} from 'module';import fs from 'fs';import path from 'path';
const pw=createRequire('C:/Users/Stream/.agents/scripts/x.mjs')('C:/Users/Stream/.agents/scripts/node_modules/playwright');
const ms=path.join(process.env.USERPROFILE,'AppData/Local/ms-playwright');let exe;for(const d of fs.readdirSync(ms).filter(d=>d.startsWith('chromium-')).sort().reverse())for(const s of['chrome-win64/chrome.exe','chrome-win/chrome.exe']){const e=path.join(ms,d,s);if(!exe&&fs.existsSync(e))exe=e}
const dir=path.dirname(process.argv[1]),v=process.argv[2];fs.writeFileSync(`${dir}/${v}.html`,fs.readFileSync(dir+'/page.html','utf8').replace('DATA',v+'.js'));
const b=await pw.chromium.launch({executablePath:exe,args:['--allow-file-access-from-files']});const p=await b.newPage({viewport:{width:460,height:560}});
p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>{if(m.type()=='error')console.log('CON',m.text())});
await p.goto('file:///'+dir.replace(/\\/g,'/')+`/${v}.html`,{timeout:60000});await p.waitForFunction(()=>window.ready,null,{timeout:60000});
const ids=await p.evaluate(()=>Object.keys(CAST.kids));for(const id of ids){if(v=='fish'&&!(await p.evaluate(i=>/fish|horse/.test(CAST.info.find(k=>k.id==i).kind),id)))continue;fs.writeFileSync(`${dir}/out_${v}/${id}.png`,Buffer.from((await p.evaluate(i=>shot(i),id)).split(',')[1],'base64'))}
await b.close();
