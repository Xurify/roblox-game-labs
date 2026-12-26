// node scripts/outside/kyuti.mjs <out.js> <kyuti.json> <folder of three.min.js> <folder for the pictures> [names]
// Like figures.mjs, for whole places: evening light, a sky, lamps that shine, no floor.
// kyuti.json: { "name": { "of": "id in out.js", "from": [x, y, z], "at": [x, y, z], "fov": 46, "lamps": [[x, y, z, "#ffd694", power]] } }
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [data, shots, three, out] = process.argv.slice(2, 6).map((p) => path.resolve(p));
const only = process.argv.slice(6);
const here = path.dirname(fileURLToPath(import.meta.url));
const html = fs.readFileSync(path.join(here, 'figures.html'), 'utf8');
const geo = html.slice(html.indexOf('function geo(e)'), html.indexOf('const K=FIGURES'));
const page = path.join(three, 'kyuti-page.html');
fs.writeFileSync(
	page,
	`<!doctype html><body style="margin:0"><script src="three.min.js"></script><script src="${pathToFileURL(data).href}"></script><script>
const W=1600,H=900,R=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});R.setSize(W,H);R.shadowMap.enabled=true;R.shadowMap.type=THREE.PCFSoftShadowMap;R.toneMapping=THREE.ACESFilmicToneMapping;R.toneMappingExposure=1.05;document.body.append(R.domElement);
${geo}
const sky=(a,b)=>{const c=document.createElement('canvas');c.width=4;c.height=256;const x=c.getContext('2d'),g=x.createLinearGradient(0,0,0,256);g.addColorStop(0,a);g.addColorStop(1,b);x.fillStyle=g;x.fillRect(0,0,4,256);const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;return t};
const made={};
const group=id=>made[id]||(made[id]=(()=>{const g=new THREE.Group(),k=FIGURES.find(f=>f.id===id);if(!k)throw new Error('no '+id);for(const e of k.parts){const glow=e.group==='glow';const o={vertexColors:true};if(!glow)o.roughness=/eyes|mouth|bowl/.test(e.group)?.35:.88;if(e.t>0){o.transparent=true;o.opacity=1-e.t;o.depthWrite=false}
const m=new THREE.Mesh(geo(e),glow?new THREE.MeshBasicMaterial(o):new THREE.MeshStandardMaterial(o));m.castShadow=!(e.t>0)&&!glow;m.receiveShadow=!glow;g.add(m)}return g})());
window.shot=s=>{const S=new THREE.Scene();S.background=sky(s.sky?.[0]||'#6d6aa6',s.sky?.[1]||'#f0a78e');S.fog=new THREE.Fog(s.sky?.[1]||'#f0a78e',s.fog||90,(s.fog||90)*3.2);
S.add(new THREE.HemisphereLight('#ffe2d2','#5d5876',s.fill??1.5));const sun=new THREE.DirectionalLight('#ffd2a0',s.sun??2.3);sun.castShadow=true;sun.shadow.mapSize.set(4096,4096);Object.assign(sun.shadow.camera,{left:-40,right:40,top:40,bottom:-40,near:1,far:160});sun.shadow.normalBias=.05;
const at=new THREE.Vector3(...s.at);sun.position.copy(at).add(new THREE.Vector3(...(s.light||[-30,34,40])));sun.target.position.copy(at);S.add(sun,sun.target);
for(const l of s.lamps||[]){const p=new THREE.PointLight(l[3]||'#ffd694',l[4]||60,l[5]||26,1.6);p.position.set(l[0],l[1],l[2]);S.add(p)}
S.add(group(s.of));const cam=new THREE.PerspectiveCamera(s.fov||40,W/H,.1,600);cam.position.set(...s.from);cam.lookAt(at);R.render(S,cam)};window.ready=1</script>`,
);
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--allow-file-access-from-files'] });
const tab = await browser.newPage({ viewport: { width: 1600, height: 900 } });
tab.on('pageerror', (e) => console.log('!', e.message));
await tab.goto(pathToFileURL(page).href);
await tab.waitForFunction('window.ready', null, { timeout: 60000 });
const ids = await tab.evaluate(() => FIGURES.map((f) => f.id));
for (const [name, s] of Object.entries(JSON.parse(fs.readFileSync(shots, 'utf8')))) {
	if (!ids.includes(s.of) || (only.length && !only.includes(name))) continue;
	await tab.evaluate((s) => shot(s), s);
	await tab.screenshot({ path: path.join(out, name + '.jpg'), type: 'jpeg', quality: 86 });
}
await browser.close();
