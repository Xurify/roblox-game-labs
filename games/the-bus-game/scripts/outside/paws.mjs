// node scripts/outside/paws.mjs <out.js of paws.luau> <folder for the pictures> [1600x900] [name ...]
// three.js comes from the net or from the file in THREE, playwright from the folder in PLAYWRIGHT
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const home = process.env.PLAYWRIGHT || path.join(process.env.USERPROFILE || process.env.HOME, '.agents/scripts/node_modules/playwright');
const { chromium } = createRequire(import.meta.url)(home);
const [data, out] = process.argv.slice(2, 4).map((p) => path.resolve(p));
const [w, h] = (process.argv[4] || '1600x900').split('x').map(Number);
const names = process.argv.slice(5);
const here = path.dirname(fileURLToPath(import.meta.url));
fs.mkdirSync(out, { recursive: true });
const page = data + '.html';
fs.writeFileSync(page, fs.readFileSync(path.join(here, 'paws.html'), 'utf8').replace('DATA', pathToFileURL(data).href).replace(/https:[^"]*three.min.js/, (u) => (process.env.THREE ? pathToFileURL(path.resolve(process.env.THREE)).href : u)));
const ms = path.join(process.env.USERPROFILE || '', 'AppData/Local/ms-playwright');
let exe;
if (fs.existsSync(ms))
	for (const d of fs.readdirSync(ms).filter((d) => d.startsWith('chromium-')))
		for (const q of ['chrome-win64/chrome.exe', 'chrome-win/chrome.exe']) if (fs.existsSync(path.join(ms, d, q))) exe = path.join(ms, d, q);
const browser = await chromium.launch({ executablePath: exe, args: ['--allow-file-access-from-files'] });
const tab = await browser.newPage({ viewport: { width: w, height: h } });
tab.on('pageerror', (e) => console.log('!', e.message));
await tab.goto(pathToFileURL(page).href);
await tab.waitForFunction('window.ready', null, { timeout: 60000 });
for (const name of await tab.evaluate(() => Object.keys(MOMENTS))) {
	if (names.length && !names.some((n) => name.startsWith(n))) continue;
	await tab.evaluate((n) => shot(n), name);
	await tab.screenshot({ path: path.join(out, name + '.jpg'), type: 'jpeg', quality: 86 });
}
await browser.close();
