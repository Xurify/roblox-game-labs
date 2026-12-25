// node scripts/start/yard.mjs <folder>: pictures of the yard. The folder needs yard.js (yard.luau) and what evening.mjs needs
import {createRequire} from 'module';import fs from 'fs';import path from 'path';
const {chromium}=createRequire('/opt/node22/lib/node_modules/')('playwright');
const here=path.dirname(new URL(import.meta.url).pathname),dir=path.resolve(process.argv[2]);fs.copyFileSync(here+'/yard.html',dir+'/yard.html');fs.copyFileSync(here+'/../../manual/fonts/DenkOne.woff2',dir+'/DenkOne.woff2');
const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--allow-file-access-from-files']});const p=await b.newPage({viewport:{width:900,height:600}});p.on('pageerror',e=>console.log(e.message));
await p.goto(`file://${dir}/yard.html`,{timeout:60000});await p.waitForFunction(()=>window.ready,null,{timeout:20000});
// eyes are 4.9 studs over the ground
const V={arrive:[[4,4.9,-36],[2,6.5,10]],over:[[0,58,-62],[2,0,0],62],door:[[24,4.9,-20],[4,7,-5]],lou:[[10,4.9,-22],[58,7,-28]],board:[[-22,4.9,-22],[-46,6.5,-30]]};
for(const[n,v]of Object.entries(V)){const u=await p.evaluate(v=>{shot(...v);return document.querySelector('canvas').toDataURL('image/jpeg',.9)},v);fs.writeFileSync(`${dir}/yard-${n}.jpg`,Buffer.from(u.split(',')[1],'base64'))}await b.close();
