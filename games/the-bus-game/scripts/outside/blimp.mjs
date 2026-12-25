// node scripts/outside/blimp.mjs <out.js> <folder with three.min.js> <folder for the pictures> <name> <query> <shots as JSON: { "side": [[x, y, z], [look at], angle] }>
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [data, three, out, name, query, shots] = process.argv.slice(2);
const here = path.dirname(fileURLToPath(import.meta.url));
const page = path.join(path.resolve(three), 'blimp-' + name + '.html');
fs.writeFileSync(page, fs.readFileSync(path.join(here, 'blimp.html'), 'utf8').replace('DATA', pathToFileURL(path.resolve(data)).href));
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
const tab = await browser.newPage({ viewport: { width: 1280, height: 760 } });
tab.on('pageerror', (e) => console.log('!', e.message));
await tab.goto(pathToFileURL(page).href + '?' + query);
await tab.waitForFunction('window.ready', null, { timeout: 120000 });
for (const [n, s] of Object.entries(JSON.parse(shots))) {
	await tab.evaluate((s) => shot(...s), s);
	await tab.screenshot({ path: path.join(out, name + '-' + n + '.jpg'), type: 'jpeg', quality: 88 });
}
await browser.close();
