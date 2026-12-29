/*
 * Builds what the demo bundles: abap2UI5 at the commit of
 * .github/abap2ui5.json and the classes of this repository - the validator
 * and the editor - transpiled together into .deps/abap2UI5/node/output.
 * webpack takes it from there (npm run build).
 *
 *   node scripts/build.mjs
 */
import fs from "node:fs";
import path from "node:path";
import {execFileSync} from "node:child_process";
import {fileURLToPath} from "node:url";

const ROOT = fileURLToPath(new URL("../../", import.meta.url));
const HOME = path.join(ROOT, ".deps", "abap2UI5");
const run = (cmd, args, cwd) => execFileSync(cmd, args, {cwd, stdio: "inherit"});

// the framework, as the lints and the unit tests of the editor take it
run("node", [".github/scripts/deps.mjs"], ROOT);
run("npm", ["ci", "--no-audit", "--no-fund"], HOME);
run("npm", ["run", "downport"], HOME);

// the classes of this repository beside it, without their unit tests
const target = path.join(HOME, "node", "downport", "addon");
fs.rmSync(target, {recursive: true, force: true});
fs.mkdirSync(target, {recursive: true});
let count = 0;
for (const file of fs.readdirSync(path.join(ROOT, "src"), {recursive: true})) {
  const base = path.basename(file);
  if (!/^z.*\.(abap|xml)$/.test(base) || base.endsWith(".testclasses.abap")) continue;
  const text = fs.readFileSync(path.join(ROOT, "src", file), "utf8");
  fs.writeFileSync(path.join(target, base), text.replace(/^[ \t]*<WITH_UNIT_TESTS>X<\/WITH_UNIT_TESTS>\r?\n/m, ""));
  count++;
}
if (count === 0) throw new Error("build.mjs: no class found under src/");

run("node", ["node/setup/downport-fix.mjs", "prepare-transpile"], HOME);
const config = JSON.parse(fs.readFileSync(path.join(HOME, "node", "setup", "abap_transpile.json"), "utf8"));
config.write_unit_tests = false;
config.write_source_map = false;
fs.writeFileSync(path.join(HOME, "web.json"), JSON.stringify(config));
run("npx", ["--no-install", "abap_transpile", "web.json"], HOME);
