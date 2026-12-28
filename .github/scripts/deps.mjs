#!/usr/bin/env node
/*
 * deps - abap2UI5 at the commit of .github/abap2ui5.json, into .deps/abap2UI5.
 *
 * The editor in src/ui is an abap2UI5 app, so the lints of main need the
 * classes of abap2UI5 to check it against. The abaplint configurations name
 * the folder .deps/abap2UI5 as a dependency; this script fills it with the
 * pinned commit, so that a check does not change with abap2UI5's main.
 * Without it abaplint clones the default branch itself.
 *
 *   node .github/scripts/deps.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const { url, commit } = JSON.parse(fs.readFileSync(path.join(ROOT, '.github', 'abap2ui5.json'), 'utf8'));
const dir = path.join(ROOT, '.deps', 'abap2UI5');
const git = (...args) => execFileSync('git', args, { cwd: dir, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim();

if (!fs.existsSync(path.join(dir, '.git'))) {
  fs.mkdirSync(dir, { recursive: true });
  git('init', '-q');
}
let head = '';
try {
  head = git('rev-parse', 'HEAD');
} catch {
  // nothing checked out yet
}
if (head !== commit) {
  git('fetch', '-q', '--depth=1', url, commit);
  git('checkout', '-q', '--detach', 'FETCH_HEAD');
}
console.log(`deps: abap2UI5 at ${commit}`);
