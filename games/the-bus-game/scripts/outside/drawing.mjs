// node scripts/outside/drawing.mjs <drawing.js> <folder of three.min.js> <folder for the pictures> [only this one]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const [data, three, out] = process.argv.slice(2, 5).map((p) => path.resolve(p));
const only = process.argv[5];
// name: [scene, eye, looks at, angle, in the dark?]. The eye is that of a player in the aisle, 4.9 high
const SHOTS = {
	case: ['case', [-0.6, 4.9, -7.6], [-4.2, 2.6, -14], 62],
	'case-near': ['case', [-2.6, 4.4, -11.4], [-3.3, 2.2, -14], 45],
	asks: ['asks', [-1.2, 4.9, -6.0], [-7.4, 4.4, -3.2], 58],
	looks: ['looks', [-1.2, 4.9, -6.0], [-7.4, 4.0, -3.2], 58],
	draws: ['draws', [-1.8, 4.9, -5.4], [-6.6, 2.6, -3.2], 55],
	'draws-over': ['draws', [-4.4, 4.4, -5.6], [-7.1, 2.3, -3.8], 40],
	duck: ['duck', [4.9, 4.7, -6.6], [6.9, 2.5, -3.3], 55],
	two: ['two', [-2.6, 4.9, -5.9], [-6.2, 2.4, -3.3], 58],
	jerk: ['jerk', [-4.7, 4.5, -5.7], [-7.1, 2.4, -3.8], 40],
	hung: ['hung', [-1.2, 5.4, -4.6], [-8.3, 6.4, -1.6], 66],
	'hung-near': ['hung', [-4.6, 6.6, -1.2], [-8.3, 7.4, 0.6], 40],
	pencil: ['pencil', [-0.6, 4.9, -2.6], [-4.6, 0.9, -1.2], 58],
	light: ['light', [-1.8, 4.9, -5.2], [-6.9, 2.9, -3.0], 55, true],
	shows: ['shows', [-0.6, 4.7, -6.2], [-5.4, 2.8, -3], 50],
	wall: ['wall', [1.5, 6.4, -11], [-8.4, 9.4, -15.4], 50],
	'wall-near': ['wall', [-4.2, 9.4, -14.4], [-8.5, 10.2, -15.2], 56],
	'paws-case': ['paws-case', [0, 0, 0], [0, 0, -1], 70],
	'paws-pencil': ['paws-pencil', [0, 0, 0], [0, 0, -1], 70],
	'paws-picture': ['paws-picture', [0, 0, 0], [0, 0, -1], 70],
};
const page = path.join(three, 'drawing-page.html');
const html = path.join(path.dirname(fileURLToPath(import.meta.url)), 'drawing.html');
fs.writeFileSync(page, fs.readFileSync(html, 'utf8').replace('DATA', pathToFileURL(data).href));
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
const tab = await browser.newPage({ viewport: { width: 1280, height: 760 }, deviceScaleFactor: 1 });
tab.on('pageerror', (e) => console.log('!', e.message));
await tab.goto(pathToFileURL(page).href);
await tab.waitForFunction('window.ready');
for (const [name, s] of Object.entries(SHOTS)) {
	if (only && only !== name) continue;
	await tab.evaluate((s) => shot(...s), s);
	await tab.screenshot({ path: path.join(out, name + '.jpg'), type: 'jpeg', quality: 88 });
}
await browser.close();
