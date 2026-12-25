// node scripts/outside/endless.mjs <out.js> <shots.json> <folder of three.min.js> <folder for the pictures>
// shots.json: { "board": { "from": [16, 3.5, -4.5], "at": [37, 3, -24], "fov": 60 } }
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [data, shots, three, out] = process.argv.slice(2).map((p) => path.resolve(p));
const here = path.dirname(fileURLToPath(import.meta.url));
const page = path.join(three, path.basename(data) + '.html');
fs.writeFileSync(page, fs.readFileSync(path.join(here, 'endless.html'), 'utf8').replace('DATA', pathToFileURL(data).href));
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
const tab = await browser.newPage({ viewport: { width: 1600, height: 900 } });
tab.on('pageerror', (e) => console.log('!', e.message));
await tab.goto(pathToFileURL(page).href);
await tab.waitForFunction('window.ready', null, { timeout: 90000 });
for (const [name, s] of Object.entries(JSON.parse(fs.readFileSync(shots, 'utf8')))) {
	await tab.evaluate((s) => shot(s.from, s.at, s.fov, s.light), s);
	await tab.screenshot({ path: path.join(out, name + '.jpg'), type: 'jpeg', quality: 86 });
}
await browser.close();
