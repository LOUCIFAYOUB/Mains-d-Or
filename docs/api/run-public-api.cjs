const fs = require('node:fs');
const path = require('node:path');

const read = (name) => fs.readFileSync(path.join(__dirname, name), 'utf8');
const collection = JSON.parse(read('main-dor-api.postman_collection.json'));
const template = JSON.parse(read('main-dor-api.postman_environment.json'));
const config = read('../../app/lib/core/config/supabase_config.dart');
const origin = config.match(/https:\/\/[a-z0-9]+\.supabase\.co/)?.[0];
const key = config.match(/sb_publishable_[A-Za-z0-9_-]+/)?.[0];
const reportPath = path.join(__dirname, 'PUBLIC_API_TEST_REPORT.md');
const allowed = new Set(['categorie', 'boutique', 'produit', 'avis']);
const pre = new Function('pm', collection.event.find((x) => x.listen === 'prerequest').script.exec.join('\n'));
const post = new Function('pm', collection.event.find((x) => x.listen === 'test').script.exec.join('\n'));
const env = Object.fromEntries(template.values.map(({key, value}) => [key, value]));
Object.assign(env, {supabase_url: origin, supabase_publishable_key: key, run_mode: 'public'});

async function get(route, params = {}) {
  const url = new URL(route, origin);
  if (url.origin !== origin || !/^\/rest\/v1\/[a-z_]+$/.test(url.pathname) ||
      !allowed.has(url.pathname.split('/').pop())) {
    throw new Error('Public route rejected');
  }
  for (const [k, value] of Object.entries(params)) url.searchParams.set(k, value);
  const response = await fetch(url, {
    method: 'GET', redirect: 'error', signal: AbortSignal.timeout(15000),
    headers: {apikey: key, Accept: 'application/json'},
  });
  const raw = await response.text();
  return {code: response.status, text: () => raw, json: () => JSON.parse(raw), headers: response.headers};
}

async function discover() {
  const response = await get('/rest/v1/produit', {
    select: 'id,nom,prix,categorie_id,boutique!inner(id,nom,ville,statut)',
    actif: 'eq.true', 'boutique.statut': 'eq.approuvee', order: 'id.asc', limit: '3',
  });
  if (response.code !== 200) throw new Error('Discovery HTTP ' + response.code);
  const rows = response.json();
  if (!Array.isArray(rows)) throw new Error('Unexpected discovery shape');
  const fixture = rows.find((row) => row.nom.trim() && row.boutique.ville.trim() &&
    !/[*\x00]/.test(row.nom + row.boutique.ville) && Number.isFinite(Number(row.prix)));
  if (fixture) {
    const productName = fixture.nom.trim();
    const city = fixture.boutique.ville.trim();
    env.product_id = String(fixture.id);
    env.category_id = String(fixture.categorie_id);
    env.boutique_id = String(fixture.boutique.id);
    env.keyword = productName.toLowerCase() === productName
      ? productName.toUpperCase() : productName.toLowerCase();
    const changedCity = city.toLowerCase() === city ? city.toUpperCase() : city.toLowerCase();
    env.city = ' ' + changedCity + ' ';
    env.min_price = '0';
    env.max_price = String(Math.max(100000, Math.ceil(Number(fixture.prix))));
  }
  return {fixture, visibleSample: rows.length};
}

function assertion(condition) {
  if (!condition) throw new Error('Assertion failed');
}

async function run() {
  const lines = ['# Public API validation', '', 'Runtime: Node compatible Postman script runner. Public GET requests only.', ''];
  let passed = 0, failed = 0, skipped = 0, assertions = 0;
  try {
    if (!origin || !key) throw new Error('Publishable configuration unavailable');
    const {fixture, visibleSample} = await discover();
    lines.push('Visible product sample: ' + visibleSample + '. Combined fixture: ' + (fixture ? 'selected' : 'unavailable') + '.', '');
    const runLocal = {};
    for (const folder of collection.item) {
      const group = folder.item.find((entry) => entry.name === 'Public read-only tests');
      for (const item of group?.item ?? []) {
        const local = {...runLocal};
        let skip = false;
        const tests = new Map();
        const pm = {
          info: {requestName: item.name},
          environment: {get: (k) => env[k]},
          variables: {get: (k) => local[k], set: (k, v) => local[k] = v},
          execution: {skipRequest: () => { skip = true; }},
          expect: (value) => ({to: {equal: (expected) => assertion(value === expected)}}),
          test: (name, test) => {
            try { test(); tests.set(name, true); } catch { tests.set(name, false); }
          },
        };
        pre(pm);
        if (skip) {
          skipped++;
          lines.push('- SKIP ' + item.name + ' (fixture or cursor unavailable)');
          continue;
        }
        if (item.request.method !== 'GET' || item.request.header.some((h) => h.key === 'Authorization')) {
          throw new Error('Collection public group contains a non-public request');
        }
        const replace = (value) => value.replace(/\{\{(\w+)\}\}/g, (_, k) => {
          if (local[k] === undefined) throw new Error('Missing request variable');
          return k === 'keyword_contains' && item.name === 'catalogue-boutique-search'
            ? encodeURIComponent('%' + fixture.boutique.nom.trim().replace(/[\\%_]/g, '\\return local[k];') + '%')
            : local[k];
        });
        const params = Object.fromEntries((item.request.url.query ?? []).map(({key, value}) => [
          key, decodeURIComponent(replace(value)),
        ]));
        const route = '/' + item.request.url.path.join('/');
        pm.response = await get(route, params);
        if (item.name === 'catalogue-boutique-search' && fixture) local.keyword = fixture.boutique.nom.trim();
        post(pm);
        if (item.name === 'catalogue-page-one') runLocal.catalogue_cursor = local.catalogue_cursor;
        if (fixture && /^catalogue-(?:product-detail|product-search|city-filter|combined|category-filter|boutique-products|boutique-detail|boutique-search)$/.test(item.name) &&
            pm.response.code === 200) {
          const expected = item.name.startsWith('catalogue-boutique-') && item.name !== 'catalogue-boutique-products'
            ? fixture.boutique.id : fixture.id;
          pm.test('Known public fixture was returned', () => assertion(pm.response.json().some((row) => row.id === expected)));
        }
        assertions += tests.size;
        const failures = [...tests].filter(([, success]) => !success).map(([name]) => name);
        if (failures.length) {
          failed++;
          lines.push('- FAIL ' + item.name + ' (HTTP ' + pm.response.code + ') — ' + failures.join(', '));
        } else {
          passed++;
          lines.push('- PASS ' + item.name + ' (HTTP ' + pm.response.code + ', ' + tests.size + ' assertions)');
        }
      }
    }
  } catch (error) {
    failed++;
    const failure = error.cause?.code ?? error.code ??
      (error.message.startsWith('Discovery HTTP ') ? error.message : error.name);
    lines.push('- RUN ERROR ' + String(failure).replace(/[^A-Za-z0-9 _-]/g, ''));
  }
  lines.push('', 'Totals: ' + passed + ' passed, ' + failed + ' failed, ' + skipped +
    ' skipped, ' + assertions + ' assertions.', '',
    'The public suite checks application visibility filters. Database ownership, inactive-row RLS and mutations require isolated authenticated fixtures.', '');
  fs.writeFileSync(reportPath, lines.join('\n'));
  console.log('Public API: ' + passed + ' passed, ' + failed + ' failed, ' + skipped +
    ' skipped, ' + assertions + ' assertions.');
  if (failed) process.exitCode = 1;
}

if (require.main === module) run();

module.exports = {collection, env, discover};
