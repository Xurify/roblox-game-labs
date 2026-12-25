// node scripts/start/look.mjs <folder written by look.luau> : a picture of every screen in it
import {createRequire} from 'module';import fs from 'fs';import path from 'path';
const {chromium}=createRequire('/opt/node22/lib/node_modules/')('playwright');
const here=path.dirname(new URL(import.meta.url).pathname),dir=path.resolve(process.argv[2]);
fs.copyFileSync(here+'/look.html',dir+'/look.html');for(const[a,b]of[['DenkOne','DenkOne'],['Nunito-ExtraBold','Nunito']])fs.copyFileSync(`${here}/../../manual/fonts/${a}.woff2`,`${dir}/${b}.woff2`);
const b=await chromium.launch();await Promise.all(fs.readdirSync(dir).filter(f=>f.endsWith('.json')).map(async f=>{const s=JSON.parse(fs.readFileSync(`${dir}/${f}`));
const p=await b.newPage({viewport:{width:s.w,height:s.h},deviceScaleFactor:s.h<500?2:1});p.on('console',m=>/too wide/.test(m.text())&&console.log(f,m.text()));p.on('pageerror',e=>console.log(f,e.message));
await p.goto(`file://${dir}/look.html`);await p.evaluate(()=>Promise.all([document.fonts.load('20px Denk'),document.fonts.load('20px Sans')]));const least=await p.evaluate(g=>show(g),s.guis);await p.waitForLoadState('networkidle');await p.waitForTimeout(250);await p.screenshot({path:`${dir}/${f.replace('.json','.jpg')}`,quality:90,type:'jpeg'});console.log(f,'smallest letters',Math.round(least*10)/10)}));await b.close();
