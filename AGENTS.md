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
- Nothing else is a dependency: abapGit installs this repository alone.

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
npm run lint:cloud            # ABAP Cloud
npm run rename                # the prefix swap: zabaputil_<type>_util_ -> znamespace_<type>_, 0 issues
npm run auto_transpile        # ABAP -> JS
npm run unit                  # the unit tests in Node.js
npm test                      # all of the above
npm run downport              # rewrites src/ to 7.02 syntax - never commit the result
```

`npm run downport` rewrites `src/` in place: run it on a copy, or restore `src/` with git
afterwards.

CI on every pull request and push to `main`: the lints for Standard ABAP and ABAP Cloud
(`ABAP_STANDARD`, `ABAP_CLOUD`), the rename check (`test_rename`), the transpiled unit tests
twice (`test_unit`: as `main` ships and after the downport, linted at v702), `sync` and the
JSON Schema Test Suite (`test_suite`, see "The test suite").
`auto_downport` pushes the downport to the branch `702` on every push to `main`, `ABAP_702`
lints it. Every action is pinned to a commit sha with the tag as a comment.

What runs without an SAP system proves that the code parses, lints and runs under the
transpiler - not that a system activates it. Say which checks ran.

## Rules

1. **Releases**: `main` is Standard ABAP from 7.50 on and ABAP Cloud; the branch `702` is
   generated - never commit to it, never commit downported source to `main`.
2. **Never `RETURNING` together with `EXPORTING` or `CHANGING`** in one method
   (`mix_returning`): it does not compile before 7.40.
3. **No SAP API in the classes** - everything system-specific goes through
   `zabaputil_cl_util_jsch_context`; a method it lacks is added in technical-api first
   (see "Needed in technical-api").
4. **No dependency** - abapGit installs this repository alone.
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

## Where the behaviour comes from

- JSON Schema 2020-12, Core and Validation - the keywords.
- RFC 8259 (JSON), RFC 6901 (JSON Pointer), RFC 3986 (URIs), ECMA-262 (patterns).
