#!/usr/bin/env node
/*
 * deps - what the editor in src/ui is checked against, into .deps/:
 *
 *   .deps/abap2UI5            abap2UI5 at the commit of .github/abap2ui5.json
 *   .deps/headless-frontend   abap2UI5/headless-frontend at the commit of
 *                             .github/headless-frontend.json
 *
 * The editor is an abap2UI5 app, and its unit tests drive it with
 * z2ui5_cl_frontend_sim of headless-frontend, so the lints of main need the
 * classes of both to check it against. The abaplint configurations name the
 * two folders as dependencies; this script fills them with the pinned
 * commits, so that a check does not change with a default branch. Without
 * it abaplint clones the default branches itself.
 *
 *   node .github/scripts/deps.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');

// folder under .deps/ -> the file that pins it
const PINS = {
  abap2UI5: 'abap2ui5.json',
  'headless-frontend': 'headless-frontend.json',
};

for (const [name, pin] of Object.entries(PINS)) {
  const { url, commit } = JSON.parse(fs.readFileSync(path.join(ROOT, '.github', pin), 'utf8'));
  const dir = path.join(ROOT, '.deps', name);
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
  console.log(`deps: ${name} at ${commit}`);
}
