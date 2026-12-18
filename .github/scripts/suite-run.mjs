#!/usr/bin/env node
/*
 * suite-run - the JSON Schema Test Suite through the transpiled classes.
 *
 * Runs every test case of validation/tests/ (mandatory) and
 * validation/tests/optional/ (optional) of a checkout of
 * https://github.com/json-schema-org/JSON-Schema-Test-Suite for one dialect:
 * the schema of each test case goes to zabaputil_cl_util_jsch=>create( ), the
 * data of each test to validate( ), and the verdict is compared with the
 * test's "valid". A test whose schema or data raises counts as failed.
 *
 * Which test cases apply is decided as the suite's validation/README.md says:
 * by "compatibility" (the pseudocode there), then by "tags" - a test case
 * whose tag asks for a behaviour the library does not provide is skipped. A
 * test case with "externalSchemas" is skipped until schemas can be
 * registered. Every skip has its reason from .github/jsch-suite.json.
 *
 * The documents are handed over as the suite has them: numbers keep their
 * digits (JSON.parse with the source text), so that 1.0 stays 1.0 and a
 * number of fifty digits keeps all of them.
 *
 *   npm run auto_transpile
 *   node .github/scripts/suite-run.mjs <suite checkout> <dialect> [out dir] [--check]
 *
 * <dialect> is a key of "dialects" in .github/jsch-suite.json (2020). The
 * report goes to <out dir>/suite-<dialect>.json and .md. With --check the
 * script fails when fewer mandatory tests pass than recorded there.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const args = process.argv.slice(2).filter((a) => !a.startsWith('--'));
const check = process.argv.includes('--check');
const [suiteDir, dialectKey, outDir = path.join(ROOT, 'node', 'suite')] = args;
const config = JSON.parse(fs.readFileSync(path.join(ROOT, '.github', 'jsch-suite.json'), 'utf8'));
const dialect = config.dialects?.[dialectKey];
if (!suiteDir || !dialect) {
  console.error('usage: node .github/scripts/suite-run.mjs <suite checkout> <dialect> [out dir] [--check]');
  console.error(`dialects: ${Object.keys(config.dialects ?? {}).join(', ')}`);
  process.exit(2);
}
const testsDir = path.join(suiteDir, 'validation', 'tests');
if (!fs.existsSync(testsDir)) {
  console.error(`suite-run: no ${testsDir}`);
  process.exit(2);
}
const output = path.join(ROOT, 'node', 'output');
if (!fs.existsSync(path.join(output, 'init.mjs'))) {
  console.error('suite-run: run npm run auto_transpile first');
  process.exit(2);
}

const init = await import(pathToFileURL(path.join(output, 'init.mjs')).href);
await init.initializeABAP();
const { zabaputil_cl_util_jsch: jsch } = await import(
  pathToFileURL(path.join(output, 'project', 'zabaputil_cl_util_jsch.clas.mjs')).href);

// numbers as the text they were written as, and the JSON written back with it
const RAW = Symbol('raw');
const parse = (text) => JSON.parse(text, (key, value, context) =>
  (typeof value === 'number' ? { [RAW]: context.source } : value));
const stringify = (value) => {
  if (value === null) return 'null';
  if (Array.isArray(value)) return `[${value.map(stringify).join(',')}]`;
  if (typeof value === 'object') {
    if (RAW in value) return value[RAW];
    return `{${Object.entries(value).map(([k, v]) => `${JSON.stringify(k)}:${stringify(v)}`).join(',')}}`;
  }
  return JSON.stringify(value);
};

// "compatibility" - the pseudocode of the suite's validation/README.md
const isCompatible = (compatibility, version) => {
  if (compatibility === undefined) return true;
  let valid = true;
  for (const constraint of String(compatibility).split(',')) {
    const m = /^(<=|=)?(\d+)$/.exec(constraint.trim());
    if (!m) throw new Error(`compatibility ${compatibility} not understood`);
    const v = Number(m[2]);
    if (m[1] === '<=') valid = version <= v;
    else if (m[1] === '=') valid = version === v;
    else valid = version >= v;
    if (version <= v) break;
  }
  return valid;
};

const str = (value) => {
  const s = new abap.types.String();
  s.set(value);
  return s;
};
const message = async (e) => {
  if (typeof e?.if_message$get_text === 'function') return (await e.if_message$get_text()).get();
  return e?.message || e?.constructor?.name || String(e);
};

// why a test case is skipped, or nothing
const skipReason = (testCase) => {
  for (const tag of testCase.tags ?? []) {
    if (config.tags?.[tag]) return config.tags[tag];
  }
  if (testCase.externalSchemas) return config.externalSchemas;
  return undefined;
};

const files = (dir) => fs.readdirSync(dir).filter((f) => f.endsWith('.json')).sort();
const groups = [
  { name: 'mandatory', dir: testsDir },
  { name: 'optional', dir: path.join(testsDir, 'optional') },
];

const report = { suite: config.commit, dialect: dialectKey, uri: dialect.uri, groups: {} };
for (const group of groups) {
  const out = { passed: 0, failed: 0, skipped: 0, files: [] };
  for (const file of files(group.dir)) {
    const content = parse(fs.readFileSync(path.join(group.dir, file), 'utf8'));
    const entry = { file, passed: 0, failed: 0, skipped: 0, failures: [], skips: [] };
    for (const testCase of content.tests) {
      if (!isCompatible(testCase.compatibility, dialect.version)) continue;
      const reason = skipReason(testCase);
      if (reason) {
        entry.skipped += testCase.tests.length;
        entry.skips.push({ case: testCase.description, tests: testCase.tests.length, reason });
        continue;
      }
      let schema;
      let schemaError;
      try {
        schema = await jsch.create({ schema: str(stringify(testCase.schema)), dialect: str(dialect.uri) });
      } catch (e) {
        schemaError = `create: ${await message(e)}`;
      }
      for (const test of testCase.tests) {
        let got;
        let error = schemaError;
        if (!error) {
          try {
            const result = await schema.get().validate({ json: str(stringify(test.data)) });
            got = (await result.get().is_valid()).get() === 'X';
          } catch (e) {
            error = `validate: ${await message(e)}`;
          }
        }
        if (!error && got === test.valid) {
          entry.passed += 1;
        } else {
          entry.failed += 1;
          entry.failures.push({
            case: testCase.description,
            test: test.description,
            expected: test.valid,
            ...(error ? { error } : { got }),
          });
        }
      }
    }
    if (entry.passed + entry.failed + entry.skipped === 0) continue;
    out.passed += entry.passed;
    out.failed += entry.failed;
    out.skipped += entry.skipped;
    out.files.push(entry);
  }
  report.groups[group.name] = out;
}

// the Markdown report
const md = [];
md.push(`# JSON Schema Test Suite - ${dialectKey}`);
md.push('');
md.push(`Suite commit \`${config.commit}\`, dialect \`${dialect.uri}\`.`);
md.push('');
md.push('| Tests | Passed | Failed | Skipped |');
md.push('| --- | ---: | ---: | ---: |');
for (const [name, g] of Object.entries(report.groups)) {
  md.push(`| ${name} | ${g.passed} | ${g.failed} | ${g.skipped} |`);
}
for (const [name, g] of Object.entries(report.groups)) {
  md.push('');
  md.push(`## ${name[0].toUpperCase()}${name.slice(1)}`);
  md.push('');
  md.push('| File | Passed | Failed | Skipped |');
  md.push('| --- | ---: | ---: | ---: |');
  for (const f of g.files) md.push(`| ${f.file} | ${f.passed} | ${f.failed} | ${f.skipped} |`);
  const failures = g.files.flatMap((f) => f.failures.map((x) => ({ file: f.file, ...x })));
  if (failures.length) {
    md.push('');
    md.push(`### Failed (${name})`);
    md.push('');
    for (const x of failures) {
      const what = x.error ? `error: ${x.error}` : `expected ${x.expected ? 'valid' : 'invalid'}, got ${x.got ? 'valid' : 'invalid'}`;
      md.push(`- ${x.file} - ${x.case} - ${x.test}: ${what.replace(/\s+/g, ' ')}`);
    }
  }
  const skips = g.files.flatMap((f) => f.skips.map((x) => ({ file: f.file, ...x })));
  if (skips.length) {
    md.push('');
    md.push(`### Skipped (${name})`);
    md.push('');
    for (const x of skips) md.push(`- ${x.file} - ${x.case} (${x.tests}): ${x.reason}`);
  }
}
fs.mkdirSync(outDir, { recursive: true });
fs.writeFileSync(path.join(outDir, `suite-${dialectKey}.json`), `${JSON.stringify(report, null, 2)}\n`);
fs.writeFileSync(path.join(outDir, `suite-${dialectKey}.md`), `${md.join('\n')}\n`);

for (const [name, g] of Object.entries(report.groups)) {
  console.log(`suite-run ${dialectKey} ${name}: ${g.passed} passed, ${g.failed} failed, ${g.skipped} skipped`);
}

if (check) {
  const recorded = dialect.recorded?.mandatory ?? 0;
  const passed = report.groups.mandatory.passed;
  if (passed < recorded) {
    console.error(`suite-run: ${passed} mandatory tests passed, fewer than the ${recorded} recorded in .github/jsch-suite.json`);
    process.exit(1);
  }
  if (passed > recorded) {
    console.log(`suite-run: ${passed} mandatory tests passed, more than the ${recorded} recorded - raise the record in .github/jsch-suite.json`);
  }
}
