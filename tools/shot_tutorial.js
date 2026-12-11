#!/usr/bin/env node
'use strict';
/*
 * Screenshots of the Setup Guide (install/tutorial.html), for looking at the page without a
 * Windows machine or a running TTS server.
 *
 *   node tools/shot_tutorial.js [--out DIR]
 *
 * DIR defaults to .ui-shots/tutorial under the repo root (git-ignored). The page is opened over
 * file:// exactly as the installer and the tray open it. Its one request, GET /health on
 * 127.0.0.1:41729, is answered here, so every state of the status block can be shown.
 *
 * Prints every console error and page error other than the expected failed /health fetch of the
 * offline shot, plus any request that would leave the machine, and exits 1 if there were any.
 * Needs only the playwright package (and its Chromium).
 */

const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '..');
const PAGE_URL = pathToFileURL(path.join(ROOT, 'install', 'tutorial.html')).href;
const HEALTH_URL = 'http://127.0.0.1:41729/health';

// What the supervisor answers in each state (the fields tutorial.html reads).
const HEALTH = {
  ready: {
    state: 'ready', error: null, backend: 'qwen3-tts', sample_rate: 24000, loading_s: null, last_load_s: 96,
    speed: 2.41, lines: 37, voice: 'qwen', lines_by_voice: { qwen: 37, piper: 4 },
  },
  loading: {
    state: 'loading', error: null, backend: 'qwen3-tts', sample_rate: 24000, loading_s: 31, last_load_s: 96,
    speed: 0, lines: 0, voice: 'piper', lines_by_voice: { qwen: 0, piper: 3 },
  },
  'error-piper': {
    state: 'error', error: 'CUDA out of memory while loading Qwen3-TTS; starting it again in 40 s',
    sample_rate: 24000, voice: 'piper', lines_by_voice: { qwen: 0, piper: 9 },
  },
  offline: null,   // the request is aborted: nothing is listening
};

const SECTIONS = [
  { id: 'wow', name: '01-wow' },
  { id: 'bridge', name: '02-bridge' },
  { id: 'certs', name: '03-certs' },
  { id: 'tools', name: '04-tools' },
  { id: 'models', name: '05-models' },
];

function parseArgs(argv) {
  let out = path.join(ROOT, '.ui-shots', 'tutorial');
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--out' && argv[i + 1]) out = path.resolve(argv[++i]);
    else if (arg.startsWith('--out=')) out = path.resolve(arg.slice('--out='.length));
    else if (arg === '-h' || arg === '--help') {
      console.log('usage: node tools/shot_tutorial.js [--out DIR]   (default: .ui-shots/tutorial)');
      process.exit(0);
    } else {
      console.error(`unknown argument: ${arg}\nusage: node tools/shot_tutorial.js [--out DIR]`);
      process.exit(2);
    }
  }
  return { out };
}

async function main() {
  const { out } = parseArgs(process.argv.slice(2));
  fs.mkdirSync(out, { recursive: true });

  const problems = [];
  const saved = [];
  const browser = await chromium.launch();

  // One page in its own context: a viewport, a /health answer, optionally reduced motion.
  async function open({ width, height, health = 'ready', reducedMotion = 'no-preference', label }) {
    const context = await browser.newContext({
      viewport: { width, height },
      deviceScaleFactor: 1,
      reducedMotion,
    });
    const page = await context.newPage();
    const offline = HEALTH[health] === null;

    await page.route(HEALTH_URL, (route) => {
      if (offline) return route.abort('connectionrefused');
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        headers: { 'Access-Control-Allow-Origin': '*' },
        body: JSON.stringify(HEALTH[health]),
      });
    });
    page.on('request', (request) => {
      const url = request.url();
      if (url.startsWith('file:') || url.startsWith('data:') || url.startsWith('blob:') || url === HEALTH_URL) return;
      problems.push(`[${label}] request leaves the page: ${request.method()} ${url}`);
    });
    page.on('console', (message) => {
      if (message.type() !== 'error') return;
      const where = message.location().url || '';
      if (offline && (where.startsWith(HEALTH_URL) || message.text().includes('127.0.0.1:41729'))) return;
      problems.push(`[${label}] console error: ${message.text()}${where ? ` (${where})` : ''}`);
    });
    page.on('pageerror', (error) => problems.push(`[${label}] page error: ${error.message}`));

    await page.goto(PAGE_URL, { waitUntil: 'load' });
    await page.evaluate(() => document.fonts.ready);
    await page.waitForFunction(() => document.getElementById('statusPill').textContent !== 'SCANNING');
    await settle(page);
    return { context, page };
  }

  // Wait for the scene that was asked for to be loaded and for its crossfade to finish.
  async function settle(page) {
    await page.waitForFunction(() => {
      const img = document.querySelector('.scene.is-active');
      const dot = document.querySelector('.scene-dot[aria-pressed="true"]');
      return img && dot && img.complete && img.naturalWidth > 0 &&
        img.getAttribute('data-scene') === dot.getAttribute('data-scene');
    });
    await page.waitForTimeout(950);
  }

  // The looping effects (logo glitch, scene drift, packets) are held at their first frame so two
  // runs give the same picture; the threads are drawn by script and show as they are.
  async function shot(target, name) {
    const file = path.join(out, `${name}.png`);
    await target.screenshot({ path: file, animations: 'disabled' });
    saved.push(file);
  }

  // The whole page in one picture. The viewport is grown to the page height instead of using
  // fullPage, which would paint the fixed backdrop behind the first screen only.
  async function fullShot(page, name) {
    const { width, height } = page.viewportSize();
    const total = await page.evaluate(() => document.documentElement.scrollHeight);
    await page.setViewportSize({ width, height: total });
    await page.waitForTimeout(400);
    await shot(page, name);
    await page.setViewportSize({ width, height });
  }

  try {
    // Desktop 1440x900: each section from the top of the page, then everything expanded.
    {
      const { context, page } = await open({ width: 1440, height: 900, label: 'desktop' });
      for (const section of SECTIONS) {
        await page.click(`#tab-${section.id}`);
        await settle(page);
        await page.evaluate(() => window.scrollTo(0, 0));
        await shot(page, `desktop-${section.name}`);
      }
      await page.click('#tab-wow');
      await page.click('#allBtn');
      await settle(page);
      await page.evaluate(() => window.scrollTo(0, 0));
      await fullShot(page, 'desktop-expand-all');
      await context.close();
    }

    // Narrower windows: the first section.
    for (const [width, height, name] of [[1024, 768, 'tablet-1024-01-wow'], [390, 844, 'mobile-390-01-wow']]) {
      const { context, page } = await open({ width, height, label: name });
      await shot(page, name);
      if (width < 600) await fullShot(page, `${name}-full`);
      await context.close();
    }

    // The status block in each state.
    for (const health of Object.keys(HEALTH)) {
      const { context, page } = await open({ width: 1440, height: 900, health, label: `status-${health}` });
      await shot(page.locator('#statusCard'), `status-${health}`);
      await context.close();
    }

    // Ambient FX switched off by hand.
    {
      const { context, page } = await open({ width: 1440, height: 900, label: 'fx-off' });
      await page.click('#fxBtn');
      await page.waitForFunction(() => !document.body.classList.contains('fx-on'));
      await page.waitForTimeout(300);
      await shot(page, 'desktop-fx-off');
      await context.close();
    }

    // prefers-reduced-motion: the page starts with FX off.
    {
      const { context, page } = await open({ width: 1440, height: 900, reducedMotion: 'reduce', label: 'reduced-motion' });
      await shot(page, 'desktop-reduced-motion');
      await context.close();
    }
  } finally {
    await browser.close();
  }

  for (const file of saved) console.log(path.relative(process.cwd(), file));
  if (problems.length) {
    console.error(`\n${problems.length} problem(s):`);
    for (const problem of problems) console.error(`  ${problem}`);
    process.exit(1);
  }
  console.log(`\n${saved.length} screenshots, no console or page errors.`);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
