// node scripts/kids/shoot.mjs <folder with three.min.js> <data.js in it> <out folder>: every shot of every scene as a png
import { createRequire } from 'module'; import fs from 'fs'; import path from 'path'; import { fileURLToPath } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [dir, data, out] = process.argv.slice(2), here = path.dirname(fileURLToPath(import.meta.url));
fs.mkdirSync(out, { recursive: true });
const file = path.resolve(dir, data.replace(/\.js$/, '.html'));
fs.writeFileSync(file, fs.readFileSync(path.join(here, 'page.html'), 'utf8').replace('DATA', data));
const b = await chromium.launch({ args: ['--allow-file-access-from-files'] }), p = await b.newPage();
p.on('pageerror', e => console.log('ERR', e.message)); p.on('console', m => m.type() == 'error' && console.log('CON', m.text()));
await p.goto('file://' + file); await p.waitForFunction(() => window.ready, null, { timeout: 60000 });
const scenes = await p.evaluate(() => KIDS.scenes.map(s => ({ name: s.name, shots: s.shots, who: s.who })));
for (const [i, s] of scenes.entries()) {
  await p.evaluate(i => scene(i), i);
  for (const [k, o] of (s.shots || [{ yaw: -20 }]).entries()) {
    if (o.face !== undefined) { const h = s.who[o.face].head; o.at = [h[0], h[1] + (o.lift ?? .62), h[2]]; o.size ??= 2.1 }
    fs.writeFileSync(path.join(out, `${s.name}-${o.name ?? k}.png`), Buffer.from((await p.evaluate(o => shot(o), o)).split(',')[1], 'base64'));
  }
}
await b.close();
