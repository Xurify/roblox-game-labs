// node scripts/start/evening.mjs <folder>: draws docs/pictures/start/evening.jpg, the picture behind the title. The folder needs
// dry.js (scripts/outside/ideas/ships.luau), town.js (town.luau), lib.js and three.min.js 0.160
import {createRequire} from 'module';import fs from 'fs';import path from 'path';
const {chromium}=createRequire('/opt/node22/lib/node_modules/')('playwright');
const here=path.dirname(new URL(import.meta.url).pathname),dir=path.resolve(process.argv[2]);fs.copyFileSync(here+'/evening.html',dir+'/evening.html');
const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:900,height:600}});p.on('pageerror',e=>console.log(e.message));
await p.goto(`file://${dir}/evening.html`,{timeout:60000});await p.waitForFunction(()=>window.ready,null,{timeout:60000});
const u=await p.evaluate(()=>{shot([-20,4.6,-66],[17,11.5,-8],44,1920,1080);return document.querySelector('canvas').toDataURL('image/jpeg',.93)});
fs.writeFileSync(here+'/../../docs/pictures/start/evening.jpg',Buffer.from(u.split(',')[1],'base64'));await b.close();
