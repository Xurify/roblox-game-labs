// Pictures of the bus without Studio: node scripts/outside/bus.mjs <bus.js> <folder with three.min.js> <out folder> [name ...]
// The views are the ones of docs/pictures/look-target, so a new picture can lie beside its target.
import { createRequire } from 'module'; import fs from 'fs'; import path from 'path'; import { fileURLToPath } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [data, dir, out, ...only] = process.argv.slice(2), here = path.dirname(fileURLToPath(import.meta.url));
const VIEWS = {
  corner: [[-0.2, 5.9, -8.4], [0.6, 4.1, -20], 70], aisle: [[0, 6.2, 9], [0, 4.4, -12], 70], bus: [[-10.5, 7.2, -35], [0, 5.2, -14], 50],
  driver: [[-2.6, 6.2, -17], [-1.2, 4.6, -24], 80], side: [[-30, 7, -4], [0, 5, 0], 60], back: [[0, 6, -10], [0, 4.4, 12], 70], galley: [[0, 5.6, 6], [3, 3.6, 16], 70], above: [[-16, 20, -30], [0, 6, -4], 50],
};
fs.mkdirSync(out, { recursive: true });
fs.copyFileSync(path.join(dir, 'three.min.js'), path.join(out, 'three.min.js')); fs.copyFileSync(data, path.join(out, 'data.js'));
fs.writeFileSync(path.join(out, 'page.html'), fs.readFileSync(path.join(here, 'bus.html'), 'utf8').replace(/https:[^"]*three\.min\.js/, 'three.min.js').replace('DATA', 'data.js'));
const b = await chromium.launch({ args: ['--allow-file-access-from-files', '--use-gl=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 1280, height: 760 } });
p.on('pageerror', e => console.log('ERR', e.message));
await p.goto('file://' + path.resolve(out, 'page.html')); await p.waitForFunction(() => window.ready, null, { timeout: 90000 });
for (const [name, v] of Object.entries(VIEWS)) if (!only.length || only.includes(name)) {
  await p.evaluate(v => shot(...v), v); await p.screenshot({ path: path.join(out, name + '.jpg'), type: 'jpeg', quality: 88 });
}
await b.close(); for (const f of ['page.html', 'data.js', 'three.min.js']) fs.unlinkSync(path.join(out, f));
