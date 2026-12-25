// node scripts/outside/stages/stages.mjs <folder with town.js, dry.js, boat.js, sub.js, air.js and three.min.js> <folder for the pictures> [0,1,2,3,4] [wide,slim,phone] [scale]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const here = path.dirname(fileURLToPath(import.meta.url));
const [from, to] = process.argv.slice(2, 4).map((p) => path.resolve(p));
const want = (process.argv[4] || '0,1,2,3,4').split(',');
const kinds = (process.argv[5] || 'wide,slim,phone').split(',');
const scale = Number(process.argv[6] || 1);
const views = JSON.parse(fs.readFileSync(path.join(here, 'views.json'), 'utf8'));
fs.copyFileSync(path.join(here, 'stages.html'), path.join(from, 'stages.html'));
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--allow-file-access-from-files'] });
await Promise.all(
	want.map(async (s) => {
		const tab = await browser.newPage({ viewport: { width: 900, height: 900 } });
		tab.on('pageerror', (e) => (console.log(s, '!', e.message), process.exit(1)));
		await tab.goto(pathToFileURL(path.join(from, 'stages.html')).href + '?s=' + s, { timeout: 120000 });
		await tab.waitForFunction('window.ready', null, { timeout: 120000 });
		for (const k of kinds) {
			const v = [...views[s][k]];
			v[3] = Math.round(v[3] * scale);
			v[4] = Math.round(v[4] * scale);
			const url = await tab.evaluate((a) => (shot(...a), document.querySelector('canvas').toDataURL('image/jpeg', 0.93)), v);
			fs.writeFileSync(path.join(to, `${s}-${k}.jpg`), Buffer.from(url.split(',')[1], 'base64'));
		}
		await tab.close();
	}),
);
await browser.close();
