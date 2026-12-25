// node scripts/outside/figures.mjs <out.js> <shots.json> <folder of three.min.js> <folder for the pictures>
// shots.json: { "front": { "row": [[0, -1.5, 0], [1, 1.5, 180]], "from": [0, 2, 9], "at": [0, 1.4, 0], "fov": 30 } }
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [data, shots, three, out] = process.argv.slice(2).map((p) => path.resolve(p));
const here = path.dirname(fileURLToPath(import.meta.url));
const page = path.join(three, 'figures-page.html');
fs.writeFileSync(page, fs.readFileSync(path.join(here, 'figures.html'), 'utf8').replace('DATA', pathToFileURL(data).href));
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
const tab = await browser.newPage({ viewport: { width: 1600, height: 900 } });
tab.on('pageerror', (e) => console.log('!', e.message));
await tab.goto(pathToFileURL(page).href);
await tab.waitForFunction('window.ready');
for (const [name, s] of Object.entries(JSON.parse(fs.readFileSync(shots, 'utf8')))) {
	await tab.evaluate((s) => shot(s.row, s.from, s.at, s.fov), s);
	await tab.screenshot({ path: path.join(out, name + '.jpg'), type: 'jpeg', quality: 88 });
}
await browser.close();
