# AGENTS.md

Single source of truth for whoever changes this repository: a JSON Schema validator in plain
ABAP - a JSON document checked against a JSON Schema without an add-on, a cloud service or
middleware, measured against the official JSON Schema Test Suite. [README.md](README.md) says
what the result is, [TODO.md](TODO.md) lists the tasks it is built by, in their order.
Everything is in English: code, comments, commit messages, documentation.

## The classes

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
| System calls | `zabaputil_cl_util_jsch_sys` | Only if the context class lacks a call - see "Needed in technical-api" |
| Context | `zabaputil_cl_util_jsch_context` | Copy of the context class of abap-util/technical-api |
| Exception | `zabaputil_cx_util_jsch_error` | Copy of the exception of abap-util/technical-api |
| Editor | `zabaputil_cl_util_jsch_editor` | The abap2UI5 app, in `src/ui` (phase 11) |

The names are fixed by TODO.md; do not invent others. A class name has at most 30
characters. The prefix can be swapped as a whole (`npm run rename` checks that every class
still lints after the swap `zabaputil_<type>_util_` -> `znamespace_<type>_`).

## What it needs: the context class

The classes reach the system only through a context class and raise one exception - both
are technical-api's, and this repository carries copies:

| Here | Master in technical-api |
| --- | --- |
| `zabaputil_cl_util_jsch_context` - trimmed to what the classes here name | `zabaputil_cl_util_util_context` |
| `zabaputil_cx_util_jsch_error` | `zabaputil_cx_util_util_error` |

- **The copies are never edited here.** A fix or a method the classes need is made in
  technical-api (with its test there) and taken over with
  `node .github/scripts/vendor-context.mjs <technical-api checkout>`: it keeps the members
  the classes here and their tests name (`zabaputil_cl_util_jsch_context=>name`), the
  `class_constructor` and everything those name in turn, under the names of this
  repository. Then move `commit` in `.github/abap-util.json` to the technical-api commit
  they were taken from.
- Before writing a system call, look it up in technical-api's `API.md` (regular expressions,
  UTF-8, code points are there). Run the script again whenever a class here names a new
  member of the context class - the copy holds only what is named.
- The workflow `sync` checks the copies against that commit with technical-api's
  `sync-check` (a change made only here fails) and reports what its `main` has more.
- Nothing else is a dependency of the validator: abapGit installs the branches `main-non-ui`
  and `702-non-ui` alone.

## The editor and the branches without it

The JSON Schema Editor is an abap2UI5 app and lives in the package `src/ui` - the only place
where a class may name abap2UI5 (`z2ui5_*`). Everything outside `src/ui` is the validator.

- **`main` holds both.** Three branches are generated from it on every push to `main`;
  never commit to them:

  | Branch | Holds | Pushed by |
  | --- | --- | --- |
  | `702` | `main` downported to 7.02 | `auto_downport` |
  | `main-non-ui` | `main` without `src/ui` | `auto_non_ui` |
  | `702-non-ui` | `702` without `src/ui` | `auto_downport`, after `702` |
- **The validator never names a class of `src/ui`**, and never abap2UI5: what the editor
  needs from it is built in `src/`, as part of the validator with its own test.
- `npm run non_ui` removes `src/ui` in place, as the workflows do - never commit the result;
  restore `src/ui` with git afterwards.
- **abap2UI5 is pinned in `.github/abap2ui5.json`**: a release and the commit of its tag.
  `npm run deps` fetches that commit into `.deps/abap2UI5` (not committed), the folder the
  abaplint configurations of `main` name as a dependency - without it abaplint clones
  abap2UI5's default branch, and a check changes with it. The editor's unit tests run in the
  transpiled abap2UI5 of the same release (`npm run unit:ui`). To move to a newer abap2UI5,
  change the release and the commit together and run `npm test`.
- **headless-frontend is pinned in `.github/headless-frontend.json`**: the commit of
  abap2UI5/headless-frontend whose simulator (`z2ui5_cl_frontend_sim`) the editor's tests
  drive it with. `npm run deps` fetches it into `.deps/headless-frontend` beside abap2UI5,
  the abaplint configurations of `main` name the folder as a dependency, and
  `npm run unit:ui` deploys its classes beside `src/` (its own tests are not run). It needs
  abap2UI5 1.152.0 or later; to move on, change the commit and run `npm test`. In a system
  it is installed beside abap2UI5 - without it the test include of the editor does not
  compile.
- **The validator is checked without abap2UI5** (`npm run lint:non_ui`,
  `.github/abaplint/non_ui.jsonc`): the source outside `src/ui`, with no abap2UI5 among the
  dependencies - a class of the validator that names the editor or `z2ui5_*` fails there.
  The transpiled unit tests of the validator and the test suite leave `src/ui` out for the
  same reason. `npm run lint:non_ui_702` (`.github/abaplint/non_ui_702.jsonc`) is the same
  check at 7.02 - it reads downported source, so run it on a copy, after `npm run downport`
  and `npm run non_ui` there.
- **The view is checked with the abap2UI5 linter** (`npm run lint:ui`, `abap2ui5lint.jsonc`):
  against UI5 1.71, the oldest abap2UI5 runs on, rendered, and with the layout of the
  view-builder chains (`chain-house-layout`).
- **The editor's tests** drive the app through `z2ui5_cl_frontend_sim` of
  abap2UI5/headless-frontend (`start_instance( )`, `set_value( )`, `click( )`), one roundtrip
  per step, and read the instance of the last roundtrip (`get_app_instance( )`). The
  simulator saves the app as a draft in the framework's draft table on every roundtrip, so
  the test class is `RISK LEVEL DANGEROUS`. Three things that cost a run:
  - assign `app( )`, the test's cast of `get_app_instance( )`, to a variable before a table
    expression on one of its attributes - `app( )->t_error[ 1 ]` does not transpile;
  - read what the app sent the browser from `get_response_json( )` as text - the 7.02 lint
    reads the simulator as `main` ships it and does not find its table types
    (`get_actions( )`, `get_messages( )`) in the downported test;
  - a model of several megabytes does not pass a roundtrip of the simulator under the
    transpiler - the size limit of a file is tested on the method.
- **Not a finding of the app**: the accessibility check of the abap2UI5 tools on the newest
  UI5 reports the button of `z2ui5:FileUploader` as not reachable with Tab. The uploader's
  `input[type=file]` takes the focus; on UI5 1.71 the check is clean.

### The demo in the browser

`web/` builds the editor as a static page: abap2UI5 at the pinned commit, the validator and
the editor are transpiled together and bundled; the ABAP runs in the browser tab, nothing is
sent to a server. The workflow `pages` builds it, tests it in a browser and publishes it
with GitHub Pages from `main` (https://abap2ui5-addons.github.io/app-json-schema/).

```bash
cd web
npm ci
npm run build                 # .deps/abap2UI5: npm ci, downport, transpile with src/; then webpack -> web/build
npm test                      # the page in a browser: the example, a valid document, a download
npm run serve                 # http://127.0.0.1:8081/app-json-schema/
```

- `web/pins.json` names the app the page starts and the UI5 release it loads.
- The build works in `.deps/abap2UI5` and leaves its `src/` as it is - the lints of `main`
  read the same folder.
- The smoke test (`web/scripts/smoke.mjs`) reads the texts of the editor's screen: a text
  changed in the editor is changed there in the same commit.
- The page is published below the repository's name, and the workflow publishes only from
  the repository it names (`github.repository`): when the repository is renamed or moved,
  change the two conditions in `pages.yaml`, the sub path in `web/scripts/` and the links
  in the same commit - otherwise the job `deploy` is skipped without an error.
- The repository's Pages source has to be "GitHub Actions" (Settings - Pages), or the job
  `deploy` fails on `main`. A pull request and a fork build and test, and publish nothing.

### Needed in technical-api

What the classes here need and the context class lacks. Until it is added there (with its
test) and taken over, it lives in ONE class of this repository, `zabaputil_cl_util_jsch_sys`,
one small method per missing call - no system call anywhere else. Each entry names the
signature it should get in technical-api.

- (none yet)

## The test suite

The [JSON Schema Test Suite](https://github.com/json-schema-org/JSON-Schema-Test-Suite) (MIT)
is the measure. It is checked out at the commit pinned in `.github/jsch-suite.json` in a
workflow and run through the transpiled classes; **its files are never committed**. Small own
cases are written into the unit tests.

- Locally: check the suite out at the pinned commit, then
  `npm run auto_transpile && npm run suite -- <suite checkout> 2020` - the report goes to
  `node/suite/` (ignored by git).
- A test case is selected for a dialect by its `compatibility`, as the suite's
  `validation/README.md` describes it.
- A skip needs a reason, written next to it in `.github/jsch-suite.json`.
- The workflow fails when fewer mandatory tests pass than recorded there; whoever improves
  the number raises the record in the same change.
- **Never claim more than is measured.** README gives the numbers with the commit of the
  suite, mandatory and optional apart. A draft is "supported" only when every mandatory test
  of it passes.

## The work of others

`LICENSES-THIRD-PARTY.txt` lists what of the work of others is **in** this repository, with
its notice and its licence. **Whoever takes something over adds it there in the same
change.** What the classes are only checked with in a workflow (the test suite) is no part
of the repository and is not listed there.

- The keywords are written from the JSON Schema specification; its text is not copied into
  code or documentation.
- Test cases of the suite are not copied into the unit tests; the unit tests have their own.

## Build & Validation

```bash
npm ci
npm run lint                  # Standard ABAP (v750)
npm run deps                  # abap2UI5 and headless-frontend at their pinned commits, into .deps/
npm run lint:cloud            # ABAP Cloud
npm run lint:non_ui           # the validator alone, without src/ui and without abap2UI5
npm run lint:non_ui_702       # the same at 7.02 - on a copy, after the downport and non_ui
npm run lint:ui               # the view of the editor: UI5 1.71, rendered, chain layout
npm run rename                # the prefix swap: zabaputil_<type>_util_ -> znamespace_<type>_, 0 issues
npm run auto_transpile        # ABAP -> JS, the validator (src/ui is left out)
npm run unit                  # the unit tests of the validator in Node.js
npm run unit:ui               # the unit tests of the editor, in the transpiled abap2UI5, with the simulator
npm test                      # all of the above
npm run downport              # rewrites src/ to 7.02 syntax - never commit the result
npm run non_ui                # removes src/ui, the editor - never commit the result
```

`npm run downport` rewrites `src/` in place: run it on a copy, or restore `src/` with git
afterwards.

CI on every pull request and push to `main`: the lints for Standard ABAP and ABAP Cloud
(`ABAP_STANDARD`, `ABAP_CLOUD`), the rename check (`test_rename`), the transpiled unit tests
twice (`test_unit`: as `main` ships and after the downport, linted at v702), `sync` and the
JSON Schema Test Suite (`test_suite`, see "The test suite").
Every workflow that lints `main` runs `npm run deps` first.
`test_non_ui` lints the source without `src/ui` and without abap2UI5, as `main` ships and
after the downport: the validator stands without the editor. `test_ui` runs the abap2UI5 linter and the unit tests of the editor.
`pages` builds the demo of `web/`, tests it in a browser and, on `main`, publishes it.
`auto_downport` pushes the downport to the branch `702` on every push to `main`, and the
same without `src/ui` to the branch `702-non-ui`; `ABAP_702` lints the downport.
`auto_non_ui` pushes `main` without `src/ui` to the branch `main-non-ui` on every push to
`main`. Every action is pinned to a commit sha with the tag as a comment.

What runs without an SAP system proves that the code parses, lints and runs under the
transpiler - not that a system activates it. Say which checks ran.

## Rules

1. **Releases**: `main` is Standard ABAP from 7.50 on and ABAP Cloud; the branches `702`,
   `main-non-ui` and `702-non-ui` are generated - never commit to them, never commit
   downported source to `main`.
2. **Never `RETURNING` together with `EXPORTING` or `CHANGING`** in one method
   (`mix_returning`): it does not compile before 7.40.
3. **No SAP API in the classes** - everything system-specific goes through
   `zabaputil_cl_util_jsch_context`; a method it lacks is added in technical-api first
   (see "Needed in technical-api").
4. **No dependency outside `src/ui`** - abapGit installs the branches `main-non-ui` and
   `702-non-ui` alone. Only
   the editor in `src/ui` needs abap2UI5; nothing outside `src/ui` names a class of
   `src/ui` or of abap2UI5.
5. **The licences** decide what may be copied - see "The work of others".
6. **Behaviour comes from the specification, not from memory**; the test suite shows how it
   is read.
7. String literals use backticks; `xsdbool( )`; `NEW #( )`.
8. Every public method has ABAP Doc and a unit test.
9. **One task, one commit**, in the order of TODO.md, the task ticked in the same commit.
   Where a task leaves a choice open, take the simplest that meets its "Done when" and
   write the decision under "Decisions".
10. Do not widen the scope: what README lists under "Not in scope" stays out.
11. No file, comment or commit names who wrote it or how; sample data is made up
    (`ACME GmbH`, `Example AG`, `https://example.com/...`).

## Decisions

Choices TODO.md left open, and what was taken.

- **Placeholder of task 0.1**: the facade itself, with a constant `product` (a constant
  called `name` does not transpile - it clashes with the `name` of a JavaScript class).
- **The JSON reader is written here** (`zabaputil_cl_util_jsch_json`). The context class
  offers `json_parse( )`, which maps JSON onto an ABAP type the caller gives (ajson's
  `to_abap( )`). A validator has no such type and needs what the mapping drops: the JSON kind
  of each value (`1`, `1.0` and `"1"`), the digits of a number as written, `null` apart from
  a missing member, member order and empty containers. The reader works on the string, with
  no sXML, the same on ABAP Cloud, 7.02 and the transpiler.
- **Numbers** are held as their text and as a normalised decimal (sign, digits without
  leading and trailing zeros, power of ten); every comparison and `multipleOf` is exact on
  that form. No `f`, no `decfloat34` on the way: both round, and the test suite has numbers
  beyond them.
- **No `class_constructor`** in the classes here: the transpiler runs it when the module is
  loaded, before the context class is - what a class needs once is set up on first use.
- **Long string literals** are built one `&&` per statement (`lv = lv && ...`): the downport
  writes all operands of one expression on one line, and 7.02 cuts a line beyond 255
  characters (`line_length` in the 7.02 lint finds it).
- **Regular expressions**: an ECMA-262 pattern is translated into one the engine of the
  context class (`regex_match( )`: PCRE where there, else POSIX) reads the same way - see
  README. A pattern the engine rejects is an error of the schema, never a silent pass.
- **The editor is part of this repository** (task 11.1), no longer a repository of its own:
  one place for the validator and the app that shows it. Who wants the validator without
  abap2UI5 installs a generated branch without it. `702` stays the downport of the whole of
  `main`, editor included - abap2UI5 runs on 7.02 as well.
- **Two branches without the editor** (task 11.6): `main-non-ui` and `702-non-ui`, one for
  each release line, named after the branch they are cut from. `702-non-ui` is pushed by
  `auto_downport` right after `702`, from the same downport - a push of a workflow starts no
  other workflow, so it cannot follow from a push to `702`. The branch `non-ui` of task 11.1
  is `main-non-ui` now; the old name is no longer pushed and is deleted by hand.
- **abap2UI5 is pinned to a release** (task 11.2), not to a commit of its `main`: the lint
  reads the source at the commit of the tag, the unit tests of the editor run in the
  package of the same release - both see the same framework.
- **The editor is `zabaputil_cl_util_jsch_editor`** (task 11.3) - `z2ui5_cl_jsch_editor` in
  app-json-schema-editor, taken over at its commit 478cc99. It carries the prefix of this
  repository, so that the prefix swap covers it; the app is started with
  `?app_start=zabaputil_cl_util_jsch_editor`. Its texts on the screen are the ones it had.
- **The editor needs abap2UI5 and nothing else.** Where it used the ui-toolkit addon (a data
  URL to bytes, bytes to UTF-8 text and back, base64) it calls the context class - the
  members are part of the copy now, taken over with the script. One install less for `main`.
- **A download is of an input the validator reads**: "Save schema" and "Save instance"
  validate first; a schema or a document that is no JSON gives the error and no file. A
  document with findings is saved - it is what was typed.
- **The demo moved with the editor** (task 11.4): `web/` and the workflow `pages` of
  app-json-schema-editor, built from this repository's `src/` and the abap2UI5 pin of
  `.github/abap2ui5.json` - one pin for the lints, the unit tests and the page. Its address
  is the project page of this repository.
- **No `RAISING` for the exception** in the editor's methods: it inherits from `cx_no_check`,
  which a signature cannot name before 7.55.

## Where the behaviour comes from

- JSON Schema 2020-12, Core and Validation - the keywords.
- RFC 8259 (JSON), RFC 6901 (JSON Pointer), RFC 3986 (URIs), ECMA-262 (patterns).
