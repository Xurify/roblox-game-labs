// node scripts/outside/later.mjs <out.js of later.luau> <folder of three.min.js> <folder for the pictures> [1600x900] [name ...]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [data, three, out] = process.argv.slice(2, 5).map((p) => path.resolve(p));
const [w, h] = (process.argv[5] || '1600x900').split('x').map(Number);
const names = process.argv.slice(6);
const here = path.dirname(fileURLToPath(import.meta.url));
fs.mkdirSync(out, { recursive: true });
const page = path.join(three, 'later-page.html');
fs.writeFileSync(page, fs.readFileSync(path.join(here, 'later.html'), 'utf8').replace('DATA', pathToFileURL(data).href));
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--allow-file-access-from-files'] });
const tab = await browser.newPage({ viewport: { width: w, height: h } });
tab.on('pageerror', (e) => console.log('!', e.message));
await tab.goto(pathToFileURL(page).href);
await tab.waitForFunction('window.ready', null, { timeout: 90000 });
for (const name of await tab.evaluate(() => Object.keys(SCENES))) {
	if (names.length && !names.some((n) => name.startsWith(n))) continue;
	await tab.evaluate((n) => shot(n), name);
	await tab.screenshot({ path: path.join(out, name + '.jpg'), type: 'jpeg', quality: 88 });
}
await browser.close();
