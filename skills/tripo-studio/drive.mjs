// Runs a snippet against the open Tripo window: node drive.mjs '<async js using page>'
import { chromium } from 'playwright-core';
const b = await chromium.connectOverCDP('http://127.0.0.1:9333');
const ctx = b.contexts()[0];
const page = ctx.pages().find(p => p.url().includes('tripo')) ?? ctx.pages()[0];
const fn = new Function('page', 'ctx', `return (async()=>{${process.argv[2]}})()`);
const out = await fn(page, ctx);
if (out !== undefined) console.log(typeof out === 'string' ? out : JSON.stringify(out, null, 1));
await b.close();
