#!/usr/bin/env node
/*
 * unit-ui - the unit tests of the editor in src/ui, without a SAP system.
 *
 * The validator's tests run in this repository's own transpiled build, which
 * leaves src/ui out: the editor needs abap2UI5. This script hands the source
 * to abap2ui5-unit (of @abap2ui5/mcp-server), which deploys it into the
 * transpiled abap2UI5 of the release .github/abap2ui5.json names and runs the
 * test classes of the editor there - a roundtrip of the test is one of the
 * framework itself, no browser. The tests drive the editor with
 * z2ui5_cl_frontend_sim of abap2UI5/headless-frontend, which is deployed
 * beside the source from .deps/headless-frontend (.github/scripts/deps.mjs,
 * the commit of .github/headless-frontend.json); its own tests are not run.
 *
 *   node .github/scripts/unit-ui.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

// the runner, pinned as the framework is
const RUNNER = '@abap2ui5/mcp-server@1.6.1';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const { release } = JSON.parse(fs.readFileSync(path.join(ROOT, '.github', 'abap2ui5.json'), 'utf8'));

// every class of src/ui that carries a test include
const ui = path.join(ROOT, 'src', 'ui');
const classes = (fs.existsSync(ui) ? fs.readdirSync(ui) : [])
  .filter((file) => file.endsWith('.clas.testclasses.abap'))
  .map((file) => file.split('.')[0]);
if (classes.length === 0) {
  // a branch without the editor, or a package without a tested class
  console.log('unit-ui: no test include in src/ui - nothing to run');
  process.exit(0);
}

// the simulator the tests drive the editor with, at its pin
const deps = spawnSync('node', [path.join(ROOT, '.github', 'scripts', 'deps.mjs')], { cwd: ROOT, stdio: 'inherit' });
if (deps.status !== 0) process.exit(deps.status ?? 2);
const simulator = path.join('.deps', 'headless-frontend', 'src');

const run = spawnSync(
  'npx',
  ['--yes', '-p', RUNNER, 'abap2ui5-unit', 'src', simulator, '--framework', release, ...classes.flatMap((name) => ['--class', name])],
  { cwd: ROOT, stdio: 'inherit' },
);
process.exit(run.status ?? 2);
