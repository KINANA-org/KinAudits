// KinAudits demo video that follows the user guide's audit cycle:
// set up once (1 Sign in, 2 Master data, 3 Questionnaire), then every month
// 4 Deal & campaign -> 5 Plan visits -> 6 Visit the shop -> 7 Review visits -> 8 Results -> back to 4.
// Usage: node cycle.mjs   (API serving the Angular build on http://localhost:5074)
import { chromium } from 'playwright';
import fs from 'node:fs';
import path from 'node:path';

const BASE = process.env.BASE ?? 'http://localhost:5074';
const OUT = path.resolve('out-cycle');
const SHOTS = path.resolve('shots-cycle');
const MOBILE = path.resolve('mobile');
fs.rmSync(OUT, { recursive: true, force: true });
fs.mkdirSync(SHOTS, { recursive: true });

// Sandbox test admin, read from the project's own dev seed script.
const seed = fs.readFileSync('D:/Projects/Github/KINANA/Audit/database/dev/seed-dev-admin.sql', 'utf8');
const user = seed.match(/user name:\s*(\S+)/)[1];
const pass = seed.match(/password\s*:\s*(\S+)/)[1];

const STEPS = [
  { n: 1, t: 'Sign in' }, { n: 2, t: 'Master data' }, { n: 3, t: 'Questionnaire' },
  { n: 4, t: 'Deal & campaign' }, { n: 5, t: 'Plan visits' }, { n: 6, t: 'Visit the shop' },
  { n: 7, t: 'Review visits' }, { n: 8, t: 'Results' },
];

const W = 1440, H = 900;
const browser = await chromium.launch();
const ctx = await browser.newContext({ viewport: { width: W, height: H }, recordVideo: { dir: OUT, size: { width: W, height: H } }, locale: 'en-US' });

// Visible mouse pointer (Playwright videos have none).
await ctx.addInitScript(() => {
  addEventListener('DOMContentLoaded', () => {
    const c = document.createElement('div');
    c.id = '__demo_cursor';
    c.style.cssText = 'position:fixed;z-index:2147483647;width:22px;height:22px;margin:-3px 0 0 -3px;pointer-events:none;left:-50px;top:-50px;transition:left .25s ease,top .25s ease';
    c.innerHTML = '<svg width="22" height="22" viewBox="0 0 22 22"><path d="M3 2l15 9-7 1.5L8 20z" fill="#111" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>';
    document.body.appendChild(c);
    addEventListener('mousemove', (e) => { c.style.left = e.clientX + 'px'; c.style.top = e.clientY + 'px'; }, true);
    addEventListener('mousedown', () => { c.animate([{ transform: 'scale(1)' }, { transform: 'scale(.75)' }, { transform: 'scale(1)' }], 260); }, true);
  });
});

const page = await ctx.newPage();
const wait = (ms) => page.waitForTimeout(ms);
const idle = () => page.waitForLoadState('networkidle').catch(() => {});
const log = [];
let shotNo = 0;
const snap = async (name) => page.screenshot({ path: path.join(SHOTS, `${String(++shotNo).padStart(2, '0')}-${name}.png`) });

// ---------- overlays ----------
function cycleSvg(active) {
  // set-up row (1-3) on the left feeding step 4; monthly loop 4-8 as a clockwise ring, 8 hands back to 4
  const cx = 820, cy = 300, R = 190, r = 44;
  const label = (x, y, t, on) => `<text x="${x}" y="${y}" text-anchor="middle" font-size="19" font-weight="${on ? 700 : 500}" fill="#fff"
      paint-order="stroke" stroke="#16214d" stroke-width="7" stroke-linejoin="round">${t.replace('&', '&amp;')}</text>`;
  const node = (x, y, s) => {
    const on = s.n === active;
    const fill = on ? '#f59e0b' : s.n <= 3 ? '#475569' : '#2563eb';
    return (on ? `<circle cx="${x}" cy="${y}" r="${r + 9}" fill="none" stroke="#fbbf24" stroke-width="4" opacity=".75"/>` : '') +
      `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="#fff" stroke-opacity="${on ? 1 : .3}" stroke-width="2"/>
      <text x="${x}" y="${y + 11}" text-anchor="middle" font-size="32" font-weight="700" fill="#fff">${s.n}</text>` + label(x, y + r + 30, s.t, on);
  };
  const deg = [180, 252, 324, 36, 108];
  const pos = deg.map((a) => [cx + R * Math.cos(a * Math.PI / 180), cy + R * Math.sin(a * Math.PI / 180)]);
  const pt = (a) => `${(cx + R * Math.cos(a * Math.PI / 180)).toFixed(1)} ${(cy + R * Math.sin(a * Math.PI / 180)).toFixed(1)}`;
  const gap = 17; // degrees kept clear around each node
  let arcs = '';
  for (let i = 0; i < 5; i++) {
    const a1 = deg[i] + gap, a2 = (i === 4 ? deg[0] + 360 : deg[i + 1] < deg[i] ? deg[i + 1] + 360 : deg[i + 1]) - gap;
    const back = i === 4;
    arcs += `<path d="M ${pt(a1)} A ${R} ${R} 0 0 1 ${pt(a2)}" fill="none" stroke="${back ? '#fbbf24' : '#94a3b8'}" stroke-width="${back ? 4 : 3}"
      ${back ? 'stroke-dasharray="10 7"' : ''} marker-end="url(#${back ? 'ahy' : 'ah'})"/>`;
  }
  const setup = [[90, cy], [250, cy], [410, cy]];
  const arrow = (x1, x2) => `<line x1="${x1}" y1="${cy}" x2="${x2}" y2="${cy}" stroke="#94a3b8" stroke-width="3" marker-end="url(#ah)"/>`;
  let s = `<svg viewBox="0 0 1100 600" width="1100" height="600" font-family="Segoe UI,Arial,sans-serif">
    <defs>
      <marker id="ah" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L10 5L0 10z" fill="#94a3b8"/></marker>
      <marker id="ahy" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto"><path d="M0 0L10 5L0 10z" fill="#fbbf24"/></marker>
    </defs>
    <text x="250" y="${cy - 80}" text-anchor="middle" font-size="19" fill="#cbd5e1" letter-spacing="2">SET UP ONCE</text>
    <text x="${cx}" y="${cy - R - 70}" text-anchor="middle" font-size="19" fill="#cbd5e1" letter-spacing="2">EVERY MONTH</text>
    <text x="${cx}" y="${cy - 4}" text-anchor="middle" font-size="24" fill="#e2e8f0" font-weight="600">Audit cycle</text>
    <text x="${cx}" y="${cy + 26}" text-anchor="middle" font-size="16" fill="#fbbf24">8 hands over to next month's 4</text>`;
  s += arcs + arrow(90 + r + 6, 250 - r - 10) + arrow(250 + r + 6, 410 - r - 10) + arrow(410 + r + 6, pos[0][0] - r - 12);
  setup.forEach(([x, y], i) => (s += node(x, y, STEPS[i])));
  pos.forEach(([x, y], i) => (s += node(x, y, STEPS[i + 3])));
  return s + '</svg>';
}

async function card(html, ms) {
  await page.evaluate((h) => {
    document.getElementById('__demo_card')?.remove();
    const el = document.createElement('div');
    el.id = '__demo_card';
    el.style.cssText = 'position:fixed;inset:0;z-index:2147483646;display:flex;flex-direction:column;align-items:center;justify-content:center;' +
      'background:radial-gradient(circle at 30% 20%,#1e3a8a,#0f172a 70%);color:#fff;font-family:Segoe UI,Arial,sans-serif;opacity:0;transition:opacity .5s';
    el.innerHTML = h;
    document.body.appendChild(el);
    requestAnimationFrame(() => (el.style.opacity = '1'));
  }, html);
  await wait(600 + ms);
}
async function uncard() {
  await page.evaluate(() => { const e = document.getElementById('__demo_card'); if (e) { e.style.opacity = '0'; setTimeout(() => e.remove(), 550); } });
  await wait(600);
}

async function chapter(n, who, where, ms = 3600) {
  const s = STEPS[n - 1];
  const phase = n <= 3 ? 'Set up once' : 'Every month';
  await card(`<div style="font-size:18px;letter-spacing:3px;opacity:.7;text-transform:uppercase">${phase}</div>
    <div style="font-size:46px;font-weight:700;margin:6px 0 2px">Step ${n} · ${s.t.replace('&', '&amp;')}</div>
    <div style="font-size:19px;opacity:.8;margin-bottom:6px">${who} &nbsp;·&nbsp; ${where}</div>
    <div style="transform:scale(.82);margin-top:-30px">${cycleSvg(n)}</div>`, ms);
  await uncard();
  await badge(n);
}

// Small persistent badge: which step of the cycle we are in.
async function badge(n) {
  await page.evaluate(([n, t]) => {
    let b = document.getElementById('__demo_badge');
    if (!b) {
      b = document.createElement('div');
      b.id = '__demo_badge';
      b.style.cssText = 'position:fixed;right:18px;bottom:110px;z-index:2147483645;background:#f59e0b;color:#111;font:700 15px Segoe UI,Arial,sans-serif;padding:7px 14px;border-radius:999px;box-shadow:0 4px 14px rgba(0,0,0,.25);pointer-events:none;direction:ltr';
      document.body.appendChild(b);
    }
    b.textContent = n ? `Step ${n}/8 · ${t}` : '';
    b.style.display = n ? 'block' : 'none';
  }, [n, n ? STEPS[n - 1].t : '']);
}

async function caption(title, sub = '') {
  await page.evaluate(([t, s]) => {
    let el = document.getElementById('__demo_cap');
    if (!el) {
      el = document.createElement('div');
      el.id = '__demo_cap';
      el.style.cssText = 'position:fixed;left:50%;bottom:26px;transform:translateX(-50%);z-index:2147483645;background:rgba(15,23,42,.9);color:#fff;' +
        'padding:13px 26px;border-radius:14px;font:600 20px/1.3 Segoe UI,Arial,sans-serif;box-shadow:0 8px 30px rgba(0,0,0,.35);text-align:center;pointer-events:none;max-width:82%;direction:ltr';
      document.body.appendChild(el);
    }
    el.innerHTML = `<div>${t}</div>` + (s ? `<div style="font-weight:400;font-size:15px;opacity:.85;margin-top:4px">${s}</div>` : '');
    el.style.display = 'block';
  }, [title, sub]);
}
const hideCaption = () => page.evaluate(() => { const e = document.getElementById('__demo_cap'); if (e) e.style.display = 'none'; });

// ---------- actions ----------
async function moveTo(loc) {
  await loc.waitFor({ state: 'visible', timeout: 6000 });
  await loc.scrollIntoViewIfNeeded().catch(() => {});
  const b = await loc.boundingBox({ timeout: 3000 });
  if (b) { await page.mouse.move(b.x + b.width / 2, b.y + b.height / 2, { steps: 12 }); await wait(350); }
}
async function clickOn(loc, pause = 1200) { await moveTo(loc); await loc.click({ timeout: 5000 }); await idle(); await wait(pause); }
async function ensureEnglish() {
  for (let i = 0; i < 2; i++) {
    const lang = await page.evaluate(() => document.documentElement.lang);
    if (lang === 'en') return;
    await page.locator('mat-toolbar button', { has: page.locator('mat-icon', { hasText: 'translate' }) }).click();
    await wait(1000);
  }
}
async function navTo(route, pause = 1500) {
  const link = page.locator(`a.nav-link[href="${route}"]`).first();
  if (!(await link.isVisible())) { await page.locator('mat-toolbar button', { has: page.locator('mat-icon', { hasText: 'menu' }) }).click(); await wait(700); }
  await clickOn(link, pause);
}
async function pick(label, option) {
  const field = page.locator('mat-form-field').filter({ hasText: label }).first();
  await clickOn(field.locator('mat-select'), 600);
  await clickOn(page.getByRole('option', { name: option }).first(), 1200);
}
async function scrollBy(px, ms = 900) {
  await page.mouse.move(W * 0.62, H * 0.5, { steps: 8 });
  for (let i = 0; i < 8; i++) { await page.mouse.wheel(0, px / 8); await wait(90); }
  await wait(ms);
}
const toTop = () => page.evaluate(() => { document.querySelectorAll('mat-sidenav-content, main, html').forEach((e) => e.scrollTo?.({ top: 0 })); });

async function step(name, fn) {
  try { await fn(); log.push(`OK   ${name}`); }
  catch (e) { log.push(`FAIL ${name}: ${e.message.split('\n')[0]}`); await page.keyboard.press('Escape').catch(() => {}); }
  await snap(name);
}

// ================= INTRO =================
await page.goto(`${BASE}/login`);
await idle();
const en0 = page.getByRole('button', { name: 'English' });
if (await en0.count()) { await en0.click(); await wait(600); }
await card(`<div style="font-size:60px;font-weight:700;letter-spacing:-.5px">KinAudits</div>
  <div style="font-size:22px;opacity:.85;margin:8px 0 0">Retail audits as one loop: set up the basics once, then every month<br/>plan visits, collect answers in shops, review them and report to the client.</div>
  <div style="transform:scale(.85);margin-top:-10px">${cycleSvg(0)}</div>`, 6500);
await uncard();

// ================= STEP 1 · Sign in =================
await chapter(1, 'Everyone', 'Sign-in page');
await step('1-sign-in', async () => {
  await caption('Sign in', 'Pick English or العربية, then enter your user name and password');
  await clickOn(page.locator('input[formcontrolname="userName"]'), 200);
  await page.locator('input[formcontrolname="userName"]').pressSequentially(user, { delay: 70 });
  await clickOn(page.locator('input[formcontrolname="password"]'), 200);
  await page.locator('input[formcontrolname="password"]').pressSequentially(pass, { delay: 55 });
  await wait(400);
  await clickOn(page.locator('button[type="submit"]'), 0);
  await page.waitForURL(/dashboard/, { timeout: 20000 });
  await idle(); await wait(800);
  await ensureEnglish(); await wait(700);
  await badge(1);
  await caption('One app, two languages', 'Each role sees only its own menu: Planning, Outlets, Catalogue, Surveys, Reports, Users');
  await wait(2200);
  const langBtn = page.locator('mat-toolbar button', { has: page.locator('mat-icon', { hasText: 'translate' }) });
  await clickOn(langBtn, 2600);
  await snap('1-arabic');
  await clickOn(langBtn, 1200);
  await ensureEnglish();
  await clickOn(page.locator('mat-toolbar button', { has: page.locator('mat-icon', { hasText: 'dark_mode' }) }), 1800);
  await clickOn(page.locator('mat-toolbar button', { has: page.locator('mat-icon', { hasText: 'light_mode' }) }), 800);
  await caption('The month at a glance', "Let's see where these numbers come from");
  await wait(2500);
});

// ================= STEP 2 · Master data =================
await chapter(2, 'Admin or operator', 'Outlets and Catalogue menus');
await step('2-outlets', async () => {
  await navTo('/master/cities', 1200);
  await caption('Where we audit', 'Places top-down: Cities → Regions → Districts');
  await wait(1500);
  await navTo('/master/outlets');
  await caption('Retail outlets', 'Every list has search, filters, an All / Active / Frozen switch, and edit, freeze and delete on each row');
  await wait(1500);
  const search = page.locator('main input').first();
  await clickOn(search, 200);
  await search.pressSequentially('ماركت', { delay: 160 });
  await idle(); await wait(1800);
  await search.fill(''); await idle(); await wait(600);
  await clickOn(page.getByRole('button', { name: /Add/ }).first(), 800);
  await caption('Adding an outlet', 'Arabic and English names, outlet type, city, region, district and address');
  await wait(2800);
  await page.keyboard.press('Escape'); await wait(800);
  await clickOn(page.locator('a.nav-link[href="/planning/outlet-import"]'), 1200);
  await caption('Many shops at once?', 'Use Import outlets');
  await wait(2000);
});
await step('2-products', async () => {
  await navTo('/master/products');
  await caption('What we audit', 'Manufacturers → Brands → Products, with packs, pack types and units. The rest of the lists work the same way');
  await wait(2500);
  await scrollBy(450, 800); await toTop(); await wait(600);
});

// ================= STEP 3 · Questionnaire =================
await chapter(3, 'Admin or operator', 'Surveys → Questions, Choice lists; Report configuration');
await step('3-choice-lists', async () => {
  await navTo('/surveys/choice-lists');
  await caption('Choice lists', 'The answer options that multiple-choice questions use');
  await wait(2300);
});
await step('3-questions', async () => {
  await navTo('/surveys/questions');
  await caption('Questions', 'Written once and reused: yes/no, numeric, monetary, multiple choice or essay, per manufacturer, brand or product');
  await wait(3000);
  await scrollBy(400, 700); await toTop(); await wait(500);
});
await step('3-report-config', async () => {
  await navTo('/planning/report-config');
  await caption('Optional: custom reports', 'Sum and percentage reports, which then appear in the campaign wizard\'s report sets');
  await wait(2800);
});

// ================= STEP 4 · Deal and campaign =================
await chapter(4, 'Admin or operator', 'Planning → Deals, Monthly schedules, Campaigns');
await step('4-deals', async () => {
  await navTo('/master/deals');
  await caption('Deals', 'A deal is the contract with a client, for example Juhayna Survey');
  await wait(2200);
  await navTo('/master/schedules');
  await caption('Monthly schedules', 'Make sure the coming months exist');
  await wait(2000);
});
await step('4-campaign-wizard', async () => {
  await navTo('/planning/campaigns');
  await caption('Campaigns', 'What we measure for the client: which areas, which products, which reports and which months');
  await wait(2200);
  await clickOn(page.locator('a[href^="/planning/campaigns/"]:not([href$="/new"])').first(), 1500);
  await caption('Wizard tab 1 · Definition & scope', 'Tick Where (cities → regions → districts) and What (manufacturers → brands → products)');
  await wait(2200);
  await scrollBy(350, 1000); await toTop(); await wait(400);
  await clickOn(page.getByRole('tab', { name: 'Report sets' }), 800);
  await caption('Wizard tab 2 · Report sets', 'The report sets the client receives, each linked to its questions');
  await wait(2600);
  await clickOn(page.getByRole('tab', { name: /Periods/ }), 800);
  await caption('Wizard tab 3 · Periods & export formats', 'Reporting periods and file types: PDF always, Word and Excel optional');
  await wait(2800);
});

// ================= STEP 5 · Plan visits =================
await chapter(5, 'Admin or operator', 'Planning → Plan visits');
await step('5-plan-visits', async () => {
  await navTo('/planning/plan-visits');
  await caption('Plan visits', 'Pick the surveyor, month and year');
  await wait(1200);
  await pick('Surveyor', 'Dev Admin');
  await idle(); await wait(1000);
  await caption('Left: the surveyor\'s plan by district · Right: assign outlets', 'Filter by city, region and district, tick the shops, pick the deal and campaign, then Assign');
  await wait(3500);
});

// ================= STEP 6 · Mobile app =================
await chapter(6, 'Surveyor', 'KinAudits mobile app (Android)');
await step('6-mobile', async () => {
  await badge(0); await hideCaption();
  const img = (f) => 'data:image/png;base64,' + fs.readFileSync(path.join(MOBILE, f)).toString('base64');
  const screens = [
    ['6-1-sign-in.png', 'Sign in (دخول)', 'The surveyor signs in with their own account'],
    ['6-2-visit-plan.png', 'Visit plan (خطة الزيارات)', 'Shops grouped by city › region › district; tap a shop and press Start (بدء)'],
    ['6-3-survey-manufacturers.png', 'Survey · Manufacturers', 'Answer by manufacturer, then brand, then product, and Save (حفظ) each section'],
    ['6-4-survey-products.png', 'Survey · Products', 'Availability, shelf facings and cold-shelf questions per product'],
    ['6-5-completeness-check.png', 'End visit (انهاء الزيارة)', 'Checks completeness first; with no signal the visit is kept and sent later'],
  ];
  for (let i = 0; i < screens.length; i++) {
    const [f, t, s] = screens[i];
    const phones = screens.map(([g], j) => `<div style="flex:none;transition:all .5s;opacity:${j === i ? 1 : j < i ? .35 : .5};transform:scale(${j === i ? 1 : .78})">
        <div style="background:#0b0b0b;border-radius:30px;padding:10px;box-shadow:0 18px 50px rgba(0,0,0,.5)">
          <img src="${img(g)}" style="display:block;height:${j === i ? 600 : 470}px;border-radius:22px"/></div></div>`).join('');
    await card(`<div style="font-size:18px;letter-spacing:3px;opacity:.7;text-transform:uppercase">Step 6 · In the shop</div>
      <div style="font-size:34px;font-weight:700;margin:6px 0 18px">${t}</div>
      <div style="display:flex;gap:26px;align-items:center;justify-content:center;width:100%">${phones}</div>
      <div style="font-size:19px;opacity:.85;margin-top:20px">${s}</div>`, 3400);
    if (i === 2) await snap('6-mobile-mid');
  }
  await uncard();
});

// ================= STEP 7 · Review visits =================
await chapter(7, 'Admin or operator', 'Planning → Visit review');
await step('7-visit-review', async () => {
  await navTo('/planning/visits', 2000);
  await caption('Visit review', 'Filter by status, surveyor, place, deal, campaign or date; each row shows shop, surveyor, month and status');
  await wait(2800);
  await clickOn(page.locator('main button', { has: page.locator('mat-icon', { hasText: 'visibility' }) }).first(), 2200);
  await caption('One visit\'s answers', 'Grouped into Manufacturers, Coolers, Brands and Products tabs');
  await wait(2200);
  for (const t of ['Brands', 'Products']) {
    const tab = page.getByRole('tab', { name: new RegExp(t) }).last();
    if (await tab.count()) await clickOn(tab, 1600);
  }
  await page.keyboard.press('Escape'); await wait(900);
});

// ================= STEP 8 · Results =================
await chapter(8, 'Back office; client users', 'Dashboard, Executions, Reports, Client portal');
await step('8-dashboard', async () => {
  await navTo('/dashboard', 2000);
  await caption('Dashboard', 'Total, completed and remaining visits, completion %, and completion by city and surveyor');
  await wait(2500);
  await scrollBy(500, 1200); await toTop(); await wait(400);
});
await step('8-executions', async () => {
  await navTo('/planning/executions');
  await caption('Executions', 'Pick a deal, campaign and reporting window; the name is generated and it waits as pending until it is run');
  await wait(2200);
  const add = page.getByRole('button', { name: /Add/ }).first();
  if (await add.count()) { await clickOn(add, 2600); await page.keyboard.press('Escape'); await wait(800); }
});
await step('8-reports', async () => {
  await navTo('/reports', 2500);
  await caption('Reports · Surveyors follow-up', 'Done and not-done visits per surveyor, as a chart and a table by month');
  await wait(2000);
  await scrollBy(450, 1400); await toTop(); await wait(400);
  await clickOn(page.locator('.mdc-tab').filter({ hasText: 'Visits log' }), 900);
  await clickOn(page.getByRole('button', { name: 'Search' }), 2200);
  await caption('Reports · Visits log', 'Completed visits with every answer; Export to Excel');
  await scrollBy(350, 1800); await toTop();
});
await step('8-client-overview', async () => {
  await navTo('/client', 1800);
  await caption('Client portal · Overview', 'Pick a report, the locations and dates, then Show. Clients only ever see their own campaigns');
  const dates = page.locator('input[type=date]');
  if (await dates.count() >= 2) {
    await clickOn(dates.nth(0), 200); await dates.nth(0).fill('2017-01-01');
    await clickOn(dates.nth(1), 200); await dates.nth(1).fill('2017-12-31');
  } else {
    // datepicker text inputs
    const from = page.locator('mat-form-field').filter({ hasText: 'From' }).locator('input').first();
    const to = page.locator('mat-form-field').filter({ hasText: 'To' }).locator('input').first();
    await clickOn(from, 200); await from.fill('01/01/2017'); await from.press('Tab');
    await clickOn(to, 200); await to.fill('31/12/2017'); await to.press('Tab');
  }
  await wait(500);
  await clickOn(page.getByRole('button', { name: 'Show' }), 3500);
  await scrollBy(300, 1500);
});
await step('8-ready-made', async () => {
  await navTo('/client/executions', 2200);
  await caption('Ready-made reports', 'One card per completed execution');
  await wait(2000);
  const open = page.locator('a[href^="/client/executions/"]').first();
  if (await open.count()) {
    await clickOn(open, 3000);
    await caption('One execution', 'Its counters, then the overview grid limited to its campaign and dates');
    await wait(1500);
    await scrollBy(500, 2000);
  }
});

// ================= CLOSE THE LOOP =================
await step('loop', async () => {
  await badge(0); await hideCaption();
  await card(`<div style="font-size:18px;letter-spacing:3px;opacity:.7;text-transform:uppercase">Close the loop</div>
    <div style="font-size:40px;font-weight:700;margin:6px 0">Next month starts again at Step 4</div>
    <div style="font-size:19px;opacity:.85">Add next month's period to the campaign, plan the visits, and the cycle repeats.</div>
    <div style="transform:scale(.82);margin-top:-30px">${cycleSvg(4)}</div>`, 4800);
  await card(`<div style="font-size:60px;font-weight:700">KinAudits</div>
    <div style="font-size:24px;opacity:.85;margin-top:12px">Set up once, then plan → visit → review → report, every month.</div>`, 3500);
});

const video = page.video();
await ctx.close();
await browser.close();
console.log(log.join('\n'));
console.log('VIDEO', await video.path());
