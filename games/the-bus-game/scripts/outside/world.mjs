// node scripts/outside/world.mjs <world.js> <folder with three.min.js> <out folder> <prefix> ['{"name":[[eye],[goal],angle]}']
import { createRequire } from 'module'; import fs from 'fs'; import path from 'path'; import { fileURLToPath } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [data, dir, out, prefix = '', views] = process.argv.slice(2), here = path.dirname(fileURLToPath(import.meta.url));
// from the seat of the driver, from the door, along the road and over the roofs
const V = views ? JSON.parse(views) : { seat: [[-3, 7, -16], [0, 6, -90], 70], left: [[-6, 8, 4], [-70, 8, -30], 70], right: [[6, 8, -4], [70, 10, -30], 70], over: [[-60, 46, 60], [20, 0, -80], 60] };
fs.mkdirSync(out, { recursive: true }); const tmp = fs.mkdtempSync(path.join(out, 'tmp'));
fs.copyFileSync(path.join(dir, 'three.min.js'), path.join(tmp, 'three.min.js')); fs.copyFileSync(data, path.join(tmp, 'data.js'));
fs.writeFileSync(path.join(tmp, 'page.html'), fs.readFileSync(path.join(here, 'world.html'), 'utf8').replace('DATA', 'data.js'));
const b = await chromium.launch({ args: ['--allow-file-access-from-files', '--use-gl=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 1280, height: 760 } });
p.on('pageerror', e => console.log('ERR', e.message));
await p.goto('file://' + path.resolve(tmp, 'page.html')); await p.waitForFunction(() => window.ready, null, { timeout: 90000 });
for (const [name, v] of Object.entries(V)) { await p.evaluate(v => shot(...v), v); await p.screenshot({ path: path.join(out, prefix + name + '.jpg'), type: 'jpeg', quality: 88 }) }
await b.close(); fs.rmSync(tmp, { recursive: true });
