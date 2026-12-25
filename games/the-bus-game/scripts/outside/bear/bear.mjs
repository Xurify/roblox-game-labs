// node scripts/outside/bear/bear.mjs [folder for a preview] : draws the storm bear and writes src/client/Storm/Fur/*.luau
// PLAYWRIGHT = path of the playwright package and CHROME = path of a browser, if they are not found by themselves
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
const here = path.dirname(fileURLToPath(import.meta.url));
const to = path.join(here, '../../../src/client/Storm/Fur');
const browser = await chromium.launch({ executablePath: process.env.CHROME });
for (const [name, part, w, h] of [['Front', 0, 288, 256], ['Below', 1, 224, 224], ['Paw', 2, 144, 192], ['BankA', 3, 288, 192], ['BankB', 4, 288, 192]]) {
	const tab = await browser.newPage();
	tab.on('pageerror', (e) => console.log('!', e.message));
	await tab.goto(pathToFileURL(path.join(here, 'bear.html')).href);
	const px = await tab.evaluate(([p, w, h]) => draw(p, w, h), [part, w, h]);
	const lines = [];
	for (let y = 0; y < h; y++) lines.push(String.fromCharCode(...px.slice(y * w * 2, (y + 1) * w * 2).map((v) => v + 48)));
	const text = lines.join('\n');
	if (text.includes(']===]')) throw Error('the text ends too early');
	fs.writeFileSync(path.join(to, name + '.luau'), `--!strict\n-- Drawn by scripts/outside/bear, do not edit. Two characters a point: light, density, 0 to 63 from "0" on\nreturn { wide = ${w}, high = ${h}, text = [===[\n${text}]===] }\n`);
	if (process.argv[2]) {
		await tab.evaluate(([px, w, h]) => { const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d'), d = x.createImageData(w, h); const S = [64, 58, 112], L = [205, 146, 164], B = [150, 110, 160]; for (let i = 0; i < w * h; i++) { const l = px[i * 2] / 63, a = px[i * 2 + 1] / 63; for (let k = 0; k < 3; k++) d.data[i * 4 + k] = (S[k] + (L[k] - S[k]) * l) * a + B[k] * .8 * (1 - a); d.data[i * 4 + 3] = 255; } x.putImageData(d, 0, 0); document.body.innerHTML = ''; c.style.width = w * 2.4 + 'px'; document.body.append(c); }, [px, w, h]);
		await tab.locator('canvas').screenshot({ path: path.join(process.argv[2], name + '.png') });
	}
	console.log(name, w, h, text.length);
}
await browser.close();
