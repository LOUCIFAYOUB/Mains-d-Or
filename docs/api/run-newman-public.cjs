const fs = require('node:fs');
const path = require('node:path');
const {collection, env, discover} = require('./run-public-api.cjs');

const reportPath = path.join(__dirname, 'NEWMAN_PUBLIC_TEST_REPORT.md');
const packagePath = process.argv[2] && path.resolve(process.argv[2]);
const allowedTables = new Set(['categorie', 'boutique', 'produit', 'avis']);

async function run() {
  const lines = ['# Newman public API validation', '', 'Public GET requests from the collection. Environment values remained in memory.', ''];
  try {
    const newman = require(packagePath || 'newman');
    const {fixture, visibleSample} = await discover();
    lines.push('Visible product sample: ' + visibleSample + '.', '');
    const items = collection.item.flatMap((folder) =>
      folder.item.find((group) => group.name === 'Public read-only tests')?.item ?? [],
    ).map((item) => structuredClone(item));

    for (const item of items) {
      const {method, url, auth, header, body} = item.request;
      if (method !== 'GET' || auth.type !== 'noauth' || body ||
          header.some((entry) => entry.key.toLowerCase() === 'authorization') ||
          url.path.length !== 3 || url.path[0] !== 'rest' || url.path[1] !== 'v1' ||
          !allowedTables.has(url.path[2]) ||
          !url.raw.startsWith('{{_base_url}}/' + url.path.join('/'))) {
        throw new Error('UnsafeProjection');
      }
      if (fixture && item.name === 'catalogue-boutique-search') {
        const keyword = fixture.boutique.nom.trim();
        const pattern = encodeURIComponent('%' + keyword.replace(/[\\%_]/g, '\\$&') + '%');
        item.event = [{
          listen: 'prerequest',
          script: {type: 'text/javascript', exec: [
            'pm.variables.set("keyword", ' + JSON.stringify(keyword) + ');',
            'pm.variables.set("keyword_contains", ' + JSON.stringify(pattern) + ');',
          ]},
        }];
      }
    }
    const publicCollection = {...collection, item: items};
    const result = await new Promise((resolve, reject) =>
      newman.run({
        collection: publicCollection,
        environment: {
          values: Object.entries(env).map(([key, value]) => ({key, value: value ?? '', enabled: true})),
        },
        reporters: [],
        ignoreRedirects: true,
        timeoutRequest: 15000,
      }, (error, summary) => error ? reject(error) : resolve(summary)),
    );
    let passed = 0, failed = 0, skipped = 0;
    for (const item of items) {
      const runtime = result.run.executions.filter((e) => e.item.name === item.name);
      const failures = result.run.failures.filter((e) => e.source?.name === item.name);
      const execution = runtime.find((e) => e.response);
      const assertionCount = execution?.assertions?.length ?? 0;
      if (failures.length || (execution && !assertionCount)) {
        failed++;
        lines.push('- FAIL ' + item.name + (execution ? ' (HTTP ' + execution.response.code + ')' : ''));
      } else if (!execution) {
        skipped++;
        lines.push('- SKIP ' + item.name);
      } else {
        passed++;
        lines.push('- PASS ' + item.name + ' (HTTP ' + execution.response.code + ', ' + assertionCount + ' assertions)');
      }
    }
    const stats = result.run.stats.assertions;
    const totals = 'Totals: ' + passed + ' passed, ' + failed + ' failed, ' + skipped +
      ' skipped, ' + stats.total + ' assertions (' + stats.failed + ' failed).';
    lines.push('', totals, '');
    console.log(totals);
    if (failed || result.run.failures.length || !passed) process.exitCode = 1;
  } catch (error) {
    const code = String(error.cause?.code ?? error.code ?? error.name).replace(/[^A-Za-z0-9_-]/g, '');
    lines.push('- Run error: ' + code, '');
    console.log('Newman public run could not complete: ' + code);
    process.exitCode = 1;
  }
  fs.writeFileSync(reportPath, lines.join('\n'));
}

run();
