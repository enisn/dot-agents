// Opens a visible Chromium with its own persistent profile for Tripo Studio.
// The user signs in there; later runs reuse the session. Drive it over CDP (port 9333).
import { chromium } from 'playwright-core';
import os from 'node:os';
import path from 'node:path';
const profile = path.join(os.homedir(), '.local/share/claude-tripo-browser');
const ctx = await chromium.launchPersistentContext(profile, {
  headless: false,
  viewport: null,
  acceptDownloads: true,
  args: ['--remote-debugging-port=9333', '--window-size=1600,1000', '--ignore-gpu-blocklist', '--enable-gpu'],
});
const page = ctx.pages()[0] ?? await ctx.newPage();
await page.goto(process.argv[2] ?? 'https://studio.tripo3d.ai/', { waitUntil: 'domcontentloaded' });
console.log('ready');
await new Promise(r => ctx.on('close', r));
