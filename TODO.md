# TODO

The tasks this repository is built by, in their order. [README.md](README.md) says what the
result is; this file says how to get there. It is written so that it can be worked through
without further questions.

## How to work with this list

- **One task, one commit.** Tick the task in the same commit. Several tasks may go into one
  pull request; the commits stay one per task.
- **In the order given.** A task may rely on everything above it.
- **Everything is in English**: code, comments, commit messages, documentation.
- **A task is done when its "Done when" holds and `npm test` is green.** Say in the commit
  body which checks ran. What runs without an SAP system proves that the code parses, lints
  and runs under the transpiler - not that a system activates it. Never claim a system test.
- **Where a task leaves a choice open**, take the simplest that meets "Done when" and write
  the decision into `AGENTS.md` under "Decisions".
- **Names are fixed here**, see "Names". Do not invent others.
- **Do not widen the scope.** What README lists under "Not in scope" stays out.
- **Something here turns out wrong**: correct it in a commit of its own that says why.

## Names

| Object | Name | Contents |
| --- | --- | --- |
| Facade | `zabaputil_cl_util_jsch` | `create( )`, `register( )`, `validate( )`, the dialects |
| JSON reader | `zabaputil_cl_util_jsch_json` | `parse( )`: a JSON text as a tree of nodes; the accessors of a node |
| Numbers | `zabaputil_cl_util_jsch_num` | A JSON number as a normalised decimal: compare, integer, multiple |
| Regular expressions | `zabaputil_cl_util_jsch_regex` | ECMA-262 to the pattern of the ABAP engine; search |
| URIs | `zabaputil_cl_util_jsch_uri` | Resolve a reference against a base URI (RFC 3986), split the fragment |
| Validator | `zabaputil_cl_util_jsch_val` | The compiled schema: resources, `$ref`, the keywords |
| Result | `zabaputil_cl_util_jsch_result` | `is_valid( )`, `errors( )`, later the output formats |
| Formats | `zabaputil_cl_util_jsch_format` | The checks of `format` (phase 5) |
| Meta-schemas | `zabaputil_cl_util_jsch_meta` | The meta-schemas of the dialects as text (phase 3, if decided) |
| Schema from type | `zabaputil_cl_util_jsch_gen` | A schema from an ABAP type (phase 7) |
| Type from schema | `zabaputil_cl_util_jsch_type` | An ABAP type description from a schema (phase 7) |
| JSONPath | `zabaputil_cl_util_jsch_path` | RFC 9535 queries (phase 8) |
| System calls | `zabaputil_cl_util_jsch_sys` | Only if the context class lacks a call - see `AGENTS.md`, "Needed in technical-api" |
| Context | `zabaputil_cl_util_jsch_context` | Copy of the context class of abap-util/technical-api |
| Exception | `zabaputil_cx_util_jsch_error` | Copy of the exception of abap-util/technical-api |
| Editor | `zabaputil_cl_util_jsch_editor` | The abap2UI5 app: a schema and a document side by side, in `src/ui` (phase 11) |

A class name has at most 30 characters (`zabaputil_cl_util_jsch_context` has exactly 30). The
prefix can be swapped as a whole later (`npm run rename` checks that every class still lints
after the swap `zabaputil_<type>_util_` -> `znamespace_<type>_`) - so build with these.

## Rules that hold for every task

1. `main` is Standard ABAP from 7.50 on and ABAP Cloud; the branches `702`, `main-non-ui`
   and `702-non-ui` are generated. Never commit to them, never commit downported source to
   `main`.
2. Never `RETURNING` together with `EXPORTING` or `CHANGING` in one method.
3. **No SAP API in the classes.** Everything system-specific goes through
   `zabaputil_cl_util_jsch_context`. Look a call up in technical-api's `API.md` before writing
   it. A method the context class lacks is added in technical-api first; until then it lives
   in `zabaputil_cl_util_jsch_sys` and is listed in `AGENTS.md`.
4. **No dependency outside `src/ui`.** abapGit installs the branches `main-non-ui` and
   `702-non-ui` alone. What is
   taken over is a renamed copy, with its notice in `LICENSES-THIRD-PARTY.txt` in the same
   change. Only the editor in `src/ui` needs abap2UI5; nothing outside `src/ui` names a class
   of `src/ui` or of abap2UI5.
5. **The test suite is not committed.** It is checked out at a pinned commit in a workflow.
   Small own cases go into the unit tests, written here.
6. **Behaviour comes from the specification, not from memory**: where a keyword is unclear,
   the text of the draft decides; the test suite shows how it is read.
7. **Never claim more than is measured.** A draft is "supported" only when every mandatory
   test of it passes; the numbers in README name the commit of the suite.
8. String literals use backticks; `xsdbool( )`; `NEW #( )`.
9. Every public method has ABAP Doc and a unit test.
10. No file, comment or commit names who wrote it or how; sample data is made up
    (`ACME GmbH`, `Example AG`, `https://example.com/...`).

## 0 - The repository

- [x] **0.1 Build setup.** As abap-documents/abap-einvoice has it: `package.json` with its
  scripts (`lint`, `lint:cloud`, `rename`, `auto_transpile`, `unit`, `test`, `downport`),
  `abaplint.jsonc`, `.github/abaplint/` (ABAP Cloud, 7.02, rename), `node/setup/`,
  `.abapgit.xml`, `.gitignore`.
  *Done when:* `npm ci && npm test` is green with the facade as a placeholder class under
  `src/`.
- [x] **0.2 Workflows.** The lints for Standard ABAP and ABAP Cloud, the rename check, the
  transpiled unit tests as `main` ships and after the downport, the push of the downport to
  the branch `702`, the lint of `702`. Every action pinned to a commit sha with the tag as a
  comment.
  *Done when:* all workflows are green on the pull request.
- [x] **0.3 The context class.** Take over `zabaputil_cl_util_jsch_context` and
  `zabaputil_cx_util_jsch_error` as copies from abap-util/technical-api, trimmed to the
  members the classes here name - with `.github/scripts/vendor-context.mjs`,
  `.github/abap-util.json` and the workflow `sync`. The copies are never edited here.
  *Done when:* the script reproduces the copies, and the sync check fails for a change made
  only here.
- [x] **0.4 `LICENSES-THIRD-PARTY.txt`.** The notice and licence of technical-api for the
  copies, and of abap-einvoice for the build setup taken over.
- [x] **0.5 `AGENTS.md` and `CLAUDE.md`.** `AGENTS.md` is the single source of truth: what
  the repository is, the classes, the rules above, build and validation, the decisions taken.
  `CLAUDE.md` only points to it.

## 1 - The core of 2020-12

- [x] **1.1 `zabaputil_cl_util_jsch_json=>parse( json )`** returns the document: a table of
  nodes, each with its JSON kind (object, array, string, number, boolean, null), its parent,
  its member name or array index, its string value, and for a number the text as written.
  The members of an object can be looked up by name. RFC 8259: whitespace, all escapes,
  `\uXXXX` with surrogate pairs, a lone surrogate becomes U+FFFD. An invalid text raises
  `zabaputil_cx_util_jsch_error` with the offset; a member name twice in one object raises.
  Also `pointer( node )` (the JSON Pointer of a node, RFC 6901), `resolve( pointer )` and
  `serialize( node )` (compact JSON, for messages).
  *Done when:* unit tests cover every kind, nested documents, every escape, a non-BMP
  character, and ten invalid texts with their offset.
- [x] **1.2 `zabaputil_cl_util_jsch_num`.** `normalize( text )` gives sign, digits and power
  of ten; `compare( a b )`, `is_integer( a )`, `is_multiple( value of )` - exact, on the
  digits.
  *Done when:* tests cover `1.0` as an integer, `-0` equal to `0`, `1e308` against
  `0.123456789`, `0.0075` as a multiple of `0.0001`, integers of fifty digits, exponents with
  sign.
- [x] **1.3 `zabaputil_cl_util_jsch_result`.** `ty_s_error` (instance location, keyword
  location, absolute keyword location, keyword, message), `is_valid( )`, `errors( )`.
- [x] **1.4 `zabaputil_cl_util_jsch_regex`.** `translate( pattern )` gives the pattern for the
  ABAP engine: `\d \D \w \W \s \S` and `.` as the classes ECMA-262 means, inside and outside a
  bracket expression; `$` as the end of the text; `\uXXXX`, `\u{...}`, `\cX`, `\xXX` as the
  character; `\/` and the other identity escapes ECMA-262 allows; a search anywhere in the
  text. `search( pattern text )` returns whether it is found; a pattern the engine rejects
  raises. What has no translation is listed in README.
  *Done when:* unit tests compare translated pattern texts, and searches of the mandatory
  `pattern` cases run under the transpiler.
- [x] **1.5 `zabaputil_cl_util_jsch_uri`.** `resolve( base reference )` after RFC 3986
  section 5 (merge, remove dot segments), `split( uri )` into the URI without fragment and the
  fragment; `urn:` and `tag:` URIs kept as they are.
  *Done when:* tests cover the examples of RFC 3986 section 5.4.1 and a `urn:uuid:` base.
- [x] **1.6 The compiled schema and the facade.** `zabaputil_cl_util_jsch=>create( schema
  dialect )` reads the schema, takes the dialect from `$schema` (else from `dialect`, by
  default 2020-12; an unknown dialect raises), and indexes every schema resource by its `$id`
  resolved against its parent's base URI. `validate( json )` returns the result;
  `zabaputil_cl_util_jsch_val` holds the evaluation. Boolean schemas `true` and `false`.
  Unknown keywords are ignored.
  *Done when:* tests validate documents against `true`, `false` and `{}`, find the resources
  of a schema with embedded `$id`s, and see `create( )` raise for an unknown dialect and for a
  schema that is no JSON.
- [x] **1.7 The assertions.** `type` (one or a list, `integer` on the digits), `enum`,
  `const` (JSON equality: `1` equals `1.0`, member order does not count), `multipleOf`,
  `maximum`, `exclusiveMaximum`, `minimum`, `exclusiveMinimum`, `maxLength` and `minLength`
  (in code points), `pattern`, `maxItems`, `minItems`, `uniqueItems`, `maxProperties`,
  `minProperties`, `required`.
  *Done when:* every keyword has a unit test with a valid and an invalid document, with the
  error's locations.
- [x] **1.8 The applicators.** `properties`, `patternProperties`, `additionalProperties`,
  `propertyNames`, `prefixItems`, `items`, `contains` with `minContains` and `maxContains`,
  `allOf`, `anyOf`, `oneOf`, `not`, `if` / `then` / `else`. The evaluation of a subschema
  returns which properties and items it evaluated, so that phase 3 can add `unevaluated*`.
  *Done when:* unit tests for each keyword, with nested errors and their locations, and the
  example of README runs as a unit test.
- [x] **1.9 `$ref` within one document and `$defs`.** A JSON Pointer fragment (with `~0`,
  `~1` and percent-encoding), a reference to an embedded resource by its `$id`, `$ref` next to
  other keywords, recursion through `$ref` that consumes the document, and a loop that does
  not (raises instead of running forever). The keyword location runs through `$ref`; the
  absolute keyword location names the target.
  *Done when:* unit tests for each case.

## 2 - The test suite in a workflow

- [x] **2.1 `.github/scripts/suite-run.mjs`.** Runs the JSON Schema Test Suite (directory
  given) through the transpiled classes for one dialect: every file of `validation/tests/`
  and of `validation/tests/optional/`, the test cases selected by their `compatibility` as the
  suite's README describes it. A test case whose tags ask for a behaviour the library does not
  provide (`format-assertion` until phase 5), or that needs a feature of a later phase, is
  skipped with its reason from `.github/jsch-suite.json`. Writes a report per dialect and per
  file - passed, failed, skipped, with the failures and the skip reasons - as JSON and as
  Markdown.
  *Done when:* the script runs locally against a checkout of the suite.
- [x] **2.2 Workflow `test_suite.yaml`.** On every pull request and push to `main`: checks
  out the suite at the commit pinned in `.github/jsch-suite.json`, runs 2.1 for 2020-12,
  writes the Markdown report into the job summary and uploads both reports. Fails when the
  number of passed mandatory tests falls below the number recorded in `.github/jsch-suite.json`
  - raise it with every change that improves it.
  *Done when:* the workflow is green on the pull request.
- [x] **2.3 The numbers in README**, with the commit of the suite, mandatory and optional
  apart, and what fails and why.

## 3 - The rest of 2020-12

- [ ] **3.1 `dependentRequired` and `dependentSchemas`.**
- [ ] **3.2 `unevaluatedProperties` and `unevaluatedItems`**, from the annotations of 1.8,
  through `$ref`, `allOf`, `anyOf`, `oneOf`, `if` / `then` / `else` and nested
  `unevaluated*`.
- [ ] **3.3 `$anchor`.**
- [ ] **3.4 `$dynamicRef` and `$dynamicAnchor`**, with the dynamic scope.
- [ ] **3.5 `register( uri schema )`**: other schemas, resolved when a `$ref` names their URI;
  the suite's `externalSchemas` registered per test case.
- [ ] **3.6 The meta-schemas** - decide the open question in README; then `$vocabulary` and
  references to the meta-schema of a dialect.
- [ ] **3.7 The numbers in README**; 2020-12 is called supported if every mandatory test
  passes.

## 4 - 2019-09 and draft-07

- [ ] **4.1 2019-09**: `$recursiveRef` / `$recursiveAnchor`, `items` as an array with
  `additionalItems`, `definitions` next to `$defs`.
- [ ] **4.2 draft-07**: `dependencies`, `$ref` that ignores the keywords next to it, `$id`
  with a plain name fragment, `definitions`; no `unevaluated*`.
- [ ] **4.3 The suite for both dialects** in the workflow, with their own recorded numbers.

## 5 - `format`

- [ ] **5.1 `zabaputil_cl_util_jsch_format`**: date-time, date, time, duration (RFC 3339);
  email, idn-email; hostname, idn-hostname; ipv4, ipv6; uri, uri-reference, iri,
  iri-reference, uri-template; uuid; json-pointer, relative-json-pointer; regex.
- [ ] **5.2 A switch in `create( )`**: `format` as an assertion or as an annotation (the
  default, as 2020-12 says); the vocabulary `format-assertion`.
- [ ] **5.3 The suite's `format-assertion` cases** run; the numbers in README.

## 6 - The output formats

- [ ] **6.1** `flag`, `basic` and `detailed` of the specification, as JSON text and as ABAP
  data.

## 7 - Schema and ABAP type

- [ ] **7.1 `zabaputil_cl_util_jsch_gen=>from_type( data )`**: a schema from a structure, a
  table, a data element - names, types, lengths, decimals; through the context class's RTTI.
- [ ] **7.2 `zabaputil_cl_util_jsch_type=>from_schema( schema )`**: an ABAP type description
  (as RTTI or as source text) from a schema.

## 8 - JSONPath

- [ ] **8.1 `zabaputil_cl_util_jsch_path`**: RFC 9535 queries on the tree of the JSON reader.
- [ ] **8.2 The JSONPath compliance test suite** in a workflow at a pinned commit, with a
  report as in 2.2.

## 9 - Performance

- [ ] **9.1 Large documents**: a document of 10 MB and a schema of 1000 definitions measured
  in the workflow; the time recorded in README.

## 10 - Documentation

- [ ] **10.1 README** turned from the plan into the documentation of what exists: the API,
  the dialects and keywords, what is not supported, the numbers of the suite.

## 11 - The editor

The JSON Schema Editor is an abap2UI5 app. It was built in a repository of its own,
`abap-util/app-json-schema-editor`, and moves into the package `src/ui` of this one: `main`
holds the validator and the editor; the branches `main-non-ui` and `702-non-ui` are `main` and
`702` without `src/ui` (task 11.6; one branch `non-ui` until then). This phase does not wait
for the phases above it - it changes nothing of the validator.

- [x] **11.1 The package and the branch.** The package `src/ui`; `npm run non_ui` removes it;
  `npm run lint:non_ui` lints the source outside it; the workflow `auto_non_ui` pushes `main`
  without it to the branch `non-ui` on every push to `main`, as `auto_downport` does for
  `702`; the workflow `test_non_ui` lints the source without `src/ui` on every pull request.
  *Done when:* `npm test` is green with the package, and `npm run lint:non_ui` is green
  without it.
- [x] **11.2 abap2UI5 in the checks.** The lints and the rename check of `main` take abap2UI5
  at the commit pinned in `.github/abap2ui5.json` (`npm run deps`); the unit tests of the
  editor run in the transpiled abap2UI5 of the same release (`npm run unit:ui`, the workflow
  `test_ui`), its view goes through the abap2UI5 linter (`npm run lint:ui`). `test_non_ui`
  and `auto_non_ui` lint without abap2UI5, so that a class of the validator that names
  abap2UI5 or the editor fails there; the transpiled unit tests of the validator and the
  test suite leave `src/ui` out.
  *Done when:* a class in `src/ui` that implements `z2ui5_if_app` passes every check of `main`,
  and the same class in `src/` fails `test_non_ui`.
- [x] **11.3 The editor**, `zabaputil_cl_util_jsch_editor` in `src/ui`: the app of
  app-json-schema-editor (`z2ui5_cl_jsch_editor` there) under the name of this repository.
  A schema and a JSON document side by side, each typed or loaded from a file; "Validate"
  lists the findings with the keyword and both locations; either input is downloaded. What
  it took from the ui-toolkit addon (base64, UTF-8) it takes from the context class, so that
  abap2UI5 is all `main` needs.
  *Done when:* the app starts under the transpiled abap2UI5 with the example, a changed
  document changes the findings, and a downloaded file holds the input.
- [x] **11.4 The browser demo.** `web/` of app-json-schema-editor: the app and the validator
  transpiled and bundled into a static page, tested in a browser, published with GitHub
  Pages by the workflow `pages`. Its notice goes into `LICENSES-THIRD-PARTY.txt`.
  *Done when:* the page built from this repository starts the editor in a browser and its
  smoke test passes.
- [x] **11.5 README**: how to install `main` (abap2UI5 first) and `non-ui`, how to start the
  editor, the picture, the link to the demo.
- [x] **11.6 A branch without the editor for each release line.** `main-non-ui` is `main`
  without `src/ui` (the branch `non-ui` of task 11.1 under its new name, pushed by
  `auto_non_ui`); `702-non-ui` is `702` without `src/ui`, pushed by `auto_downport` right
  after `702`. `npm run lint:non_ui_702` lints downported source without `src/ui` and
  without abap2UI5; `test_non_ui` runs it on every pull request.
  *Done when:* on a copy, the downport without `src/ui` lints with 0 issues at v702, and a
  class of `src/ui` copied into `src/` fails that lint.
- [x] **11.7 The repository's new address.** The repository is `abap2UI5-addons/app-json-schema`
  now: the workflow `pages` publishes from that repository, the demo is at
  https://abap2ui5-addons.github.io/app-json-schema/ and served below that sub path locally,
  `package.json` names the new address.
  *Done when:* the smoke test passes below the new sub path, and no file names the old
  address of the repository or of its demo.
- [x] **11.8 The repository's new name inside it.** `app-json-schema` instead of `abap-json-schema`: the title
  of the README, the package name, the constant `product` of the facade with its test, the
  name in `.abapgit.xml` and in `LICENSES-THIRD-PARTY.txt`; the copyright line of `LICENSE`
  names `abap2UI5-addons`. The classes keep their names, and the links to
  `abap-util/technical-api` stay - that repository did not move.
  *Done when:* `npm test` is green and no file names the repository by its old name.
