#!/usr/bin/env node
/*
 * vendor-context - the context class and the exception of technical-api,
 * trimmed to what the JSON Schema classes need, under the names of this repository.
 *
 * The JSON Schema classes reach the system only through the context class of
 * abap-util/technical-api (zabaputil_cl_util_util_context) and raise its
 * exception (zabaputil_cx_util_util_error). abapGit has no dependencies, so
 * this repository carries copies of both:
 *
 *   zabaputil_cl_util_util_context -> zabaputil_cl_util_jsch_context (trimmed)
 *   zabaputil_cx_util_util_error   -> zabaputil_cx_util_jsch_error
 *
 * The copy of the context class holds the members the JSON Schema classes and their
 * tests name (zabaputil_cl_util_jsch_context=>name), the class_constructor,
 * and everything those name in turn - a method, a type, a constant, an
 * attribute - until nothing is added. A word that is the name of a member
 * counts, wherever it stands: the copy may hold a member too many, never one
 * too few. technical-api stays the master: a fix is made there and taken
 * over with this script.
 *
 *   node .github/scripts/vendor-context.mjs <technical-api checkout>
 *
 * .github/abap-util.json names the copies for technical-api's sync-check.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const master = process.argv[2];
if (!master || !fs.existsSync(path.join(master, 'src', 'zabaputil_cl_util_util_context.clas.abap'))) {
  console.error('usage: node .github/scripts/vendor-context.mjs <technical-api checkout>');
  process.exit(2);
}

const RENAME = [
  ['zabaputil_cl_util_util_context', 'zabaputil_cl_util_jsch_context'],
  ['zabaputil_cx_util_util_error', 'zabaputil_cx_util_jsch_error'],
];
const rename = (text) => RENAME.reduce(
  (acc, [from, to]) => acc.replaceAll(from, to).replaceAll(from.toUpperCase(), to.toUpperCase()), text);
const COPIES = new Set(RENAME.map(([, to]) => to));

// the code of a line: no comment, the literals blanked - where a statement ends
function code(line) {
  if (/^\s*\*/.test(line)) return '';
  let out = '';
  let quote = null;
  for (const ch of line) {
    if (quote) {
      if (ch === quote) quote = null;
      out += ' ';
    } else if (ch === '`' || ch === "'" || ch === '|') {
      quote = ch;
      out += ' ';
    } else if (ch === '"') {
      break;
    } else {
      out += ch;
    }
  }
  return out;
}

// the words of a text: what could be the name of a member
const words = (text) => new Set(text.toLowerCase().match(/[a-z_][a-z0-9_]*/g) ?? []);

// the names a statement of the definition declares
function declared(statement) {
  const text = statement.map(code).join(' ').toLowerCase().replace(/\s+/g, ' ').trim();
  const m = /^(class-methods|methods|types|constants|data|class-data|aliases|events|class-events)\b:?\s*(.*)$/.exec(text);
  if (!m) return [];
  const body = m[2];
  const begin = /begin of (?:enum )?([a-z_][a-z0-9_]*)/.exec(body);
  if (begin) return [begin[1]];
  // a chain: the first word of every part
  return body.split(',').map((part) => /^\s*([a-z_][a-z0-9_]*)/.exec(part)?.[1]).filter(Boolean);
}

const source = fs.readFileSync(path.join(master, 'src', 'zabaputil_cl_util_util_context.clas.abap'), 'utf8');
const lines = source.split('\n');
const start = lines.findIndex((l) => /^CLASS \S+ IMPLEMENTATION\./i.test(l));
const definition = lines.slice(0, start);
const implementation = lines.slice(start);

// the definition in chunks: a statement with the comments and blank lines before it
const chunks = [];
let pending = [];
let open = false;
for (const line of definition) {
  pending.push(line);
  const c = code(line).trim();
  if (c) open = true;
  if (open && c.endsWith('.')) {
    chunks.push({ lines: pending, names: declared(pending.filter((l) => code(l).trim())) });
    pending = [];
    open = false;
  }
}
const tail = pending;

// the implementation in methods
const methods = new Map();
const implChunks = [];
for (let i = 0; i < implementation.length; i++) {
  const m = /^\s*METHOD\s+([^\s.]+)\s*\./i.exec(implementation[i]);
  if (!m) {
    implChunks.push({ lines: [implementation[i]] });
    continue;
  }
  let j = i;
  while (!/^\s*ENDMETHOD\s*\./i.test(implementation[j])) j++;
  const chunk = { lines: implementation.slice(i, j + 1), method: m[1].toLowerCase() };
  methods.set(chunk.method, chunk);
  implChunks.push(chunk);
  i = j;
}

const members = new Map();
for (const chunk of chunks) for (const name of chunk.names) members.set(name, chunk);

// the roots: what the JSON Schema classes, their tests and the exception name
const roots = new Set(['class_constructor']);
const exception = fs.readFileSync(path.join(master, 'src', 'zabaputil_cx_util_util_error.clas.abap'), 'utf8');
const users = [rename(exception)];
// every package: the editor in src/ui names members as well
for (const file of fs.readdirSync(path.join(ROOT, 'src'), { recursive: true })) {
  const name = path.basename(file);
  if (!name.endsWith('.abap') || [...COPIES].some((c) => name.startsWith(`${c}.`))) continue;
  users.push(fs.readFileSync(path.join(ROOT, 'src', file), 'utf8'));
}
for (const text of users) {
  for (const m of text.toLowerCase().matchAll(/zabaputil_cl_util_jsch_context=>([a-z_][a-z0-9_]*)/g)) roots.add(m[1]);
}

// the closure
const keep = new Set();
const queue = [...roots];
while (queue.length) {
  const name = queue.pop();
  if (keep.has(name)) continue;
  if (!members.has(name) && !methods.has(name)) continue;
  keep.add(name);
  const text = [...(members.get(name)?.lines ?? []), ...(methods.get(name)?.lines ?? [])].join('\n');
  for (const word of words(text)) {
    if (!keep.has(word) && (members.has(word) || methods.has(word))) queue.push(word);
  }
}
const missing = [...roots].filter((r) => !members.has(r) && !methods.has(r));
if (missing.length) {
  console.error(`vendor-context: the master has no ${missing.join(', ')}`);
  process.exit(1);
}

const out = [];
for (const chunk of chunks) {
  if (chunk.names.length === 0 || chunk.names.some((n) => keep.has(n))) out.push(...chunk.lines);
}
out.push(...tail);
for (const chunk of implChunks) {
  if (!chunk.method || keep.has(chunk.method)) out.push(...chunk.lines);
}
// no run of blank lines where members were left out
const text = rename(out.join('\n')).replace(/\n(\s*\n){2,}/g, '\n\n');

const target = path.join(ROOT, 'src');
// the copies carry no test include: the flag goes, with the indentation of
// its line - left behind, it moved </VSEOCLASS> and abapGit wrote the file
// back differently on the next pull
fs.writeFileSync(path.join(target, 'zabaputil_cl_util_jsch_context.clas.abap'), text);
fs.writeFileSync(path.join(target, 'zabaputil_cl_util_jsch_context.clas.xml'),
  rename(fs.readFileSync(path.join(master, 'src', 'zabaputil_cl_util_util_context.clas.xml'), 'utf8'))
    .replace(/^[ \t]*<WITH_UNIT_TESTS>X<\/WITH_UNIT_TESTS>\n/m, ''));
fs.writeFileSync(path.join(target, 'zabaputil_cx_util_jsch_error.clas.abap'), rename(exception));
fs.writeFileSync(path.join(target, 'zabaputil_cx_util_jsch_error.clas.xml'),
  rename(fs.readFileSync(path.join(master, 'src', 'zabaputil_cx_util_util_error.clas.xml'), 'utf8'))
    .replace(/^[ \t]*<WITH_UNIT_TESTS>X<\/WITH_UNIT_TESTS>\n/m, ''));

console.log(`vendor-context: ${keep.size} members of ${new Set([...members.keys(), ...methods.keys()]).size}, ` +
  `${text.split('\n').length} lines`);
