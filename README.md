# app-json-schema

Validate JSON against JSON Schema purely in ABAP – checked against the official test suite.

> **Status: in progress.** Built: the JSON reader, exact numbers, the pattern translation, the
> core keywords of 2020-12 and `$ref` within one document (phases 0 to 2 of
> [TODO.md](TODO.md)), and the editor (phase 11). The rest of this file is the plan; TODO.md is the list of tasks it is
> built by, in their order. **2020-12 is not fully supported yet** - see the numbers below.

## JSON Schema Editor

Edit a schema and a JSON document side by side and see which values fail validation.

**[Try it in the browser](https://abap2ui5-addons.github.io/app-json-schema/)** without an SAP login:
the ABAP of the validator and of the editor runs in the browser tab, nothing is sent to a server.

![The JSON Schema Editor: a schema and a document side by side, one finding below](docs/editor.png)

The editor is an [abap2UI5](https://github.com/abap2UI5/abap2UI5) app and part of this
repository - see [The editor and the branches](#the-editor-and-the-branches) for how to
install and start it.

## What it is for

A JSON Schema says what a JSON document has to look like: which members an object has, which
of them are required, what type a value is, how long a text may be, which pattern it follows.
Interfaces describe their payloads that way - OpenAPI, AsyncAPI, configuration files, events.

This repository checks a JSON document against such a schema in plain ABAP: no add-on, no
cloud service, no middleware. A caller passes the document and the schema as strings and gets
back whether the document is valid and, if not, what is wrong with it - where in the document,
which keyword of the schema failed, and a text a person can read.

## What it does

- **Validate**: a JSON document against a JSON Schema, both given as strings.
- **Compile once, validate many**: a schema is read once; the object it gives validates any
  number of documents.
- **Errors with their place**: every error carries the instance location (a JSON Pointer into
  the document), the keyword location (the path through the schema that failed, `$ref`
  included), the absolute keyword location (the URI of the keyword in the schema resource it
  is in), and a message.
- **Drafts**: 2020-12 first, then 2019-09 and draft-07. The dialect comes from `$schema`; a
  schema without one is read in the dialect the caller names, 2020-12 by default.
- **References**: `$ref` within the schema, `$defs`, `$id`, `$anchor`, `$dynamicRef`, and
  references to other schemas the caller registers. Nothing is fetched over the network.
- **`format`** as an optional assertion: date-time, date, time, duration, email, hostname,
  ipv4, ipv6, uri, uri-reference, uuid, json-pointer, regex and the others of the
  specification. By default `format` is an annotation only, as 2020-12 says.

```abap
" compile the schema once
DATA(lo_schema) = zabaputil_cl_util_jsch=>create(
  `{"type":"object","required":["name","vat_id"],` &&
  ` "properties":{"name":{"type":"string","minLength":1},` &&
  `              "vat_id":{"type":"string","pattern":"^DE[0-9]{9}$"}}}` ).

" validate a document
DATA(lo_result) = lo_schema->validate( `{"name":"ACME GmbH","vat_id":"DE12345"}` ).

IF lo_result->is_valid( ) = abap_false.
  LOOP AT lo_result->errors( ) INTO DATA(ls_error).
    " ls_error-instance_location  /vat_id
    " ls_error-keyword_location   /properties/vat_id/pattern
    " ls_error-message            does not match the pattern ^DE[0-9]{9}$
  ENDLOOP.
ENDIF.

" another schema the first one refers to, registered by its URI
lo_schema->register( uri    = `https://example.com/address.json`
                     schema = lv_address_schema ).
```

## How it is built

| Part | Does |
| --- | --- |
| JSON reader | Reads a JSON text (RFC 8259) into a tree of nodes: the JSON type of every value, numbers as their exact digits, member names and their order |
| Numbers | Compares, checks for an integer and for a multiple exactly, on the digits - no rounding |
| Regular expressions | Turns an ECMA-262 pattern into one the ABAP engine reads the same way |
| URIs | Resolves `$id` and `$ref` against the base URI (RFC 3986) |
| Validator | The keywords, evaluated on the tree, with the annotations that `unevaluated*` need |
| Result | `is_valid( )`, `errors( )`, and later the output formats of the specification |
| Facade | `create( )`, `register( )`, `validate( )` |

### Why a JSON reader of its own

technical-api's context class reads JSON with `json_parse( )` - into an ABAP type the caller
gives. A validator has no type to give: it needs the JSON itself - which type a value has (`1`
and `"1"` and `1.0` are three different things to a schema), the exact digits of a number,
`null` apart from a missing member, empty objects and arrays. So the reader is written here: a
small RFC 8259 reader on strings, with no sXML and no system call, that runs the same on
ABAP Cloud, on 7.02 and under the transpiler.

### Numbers

JSON numbers have no limit of size or precision; ABAP types do. A number is held as its text
and as a normalised decimal: a sign, the digits without leading and trailing zeros, and a
power of ten. `minimum`, `maximum`, `multipleOf`, `const`, `enum` and the integer check work on
that form exactly - `1.0` is an integer, `1e308` is no multiple of `0.123456789`, and an integer
of fifty digits keeps all of them. Nothing is converted to `f` or `decfloat34` on the way.

### Regular expressions

JSON Schema writes `pattern` and `patternProperties` in ECMA-262 (JavaScript) syntax; ABAP has
PCRE from 7.55 on and on ABAP Cloud, and POSIX below. The context class of technical-api takes
PCRE where it is there and POSIX otherwise. The pattern is therefore translated first: `\d`,
`\w`, `\s` and `.` become the explicit classes ECMA-262 means (in PCRE `\s` and `.` mean other
characters), `$` becomes the end of the text, `\uXXXX` and `\u{...}` become the character, a blank
and `#` become `[ ]` and `[#]` (ABAP's PCRE skips white space and reads `#` as a comment), a
pattern is searched for anywhere in the text, not matched as a whole. What has no equivalent is
reported as an error of the schema, not silently matched differently.

What the translation does not cover - the engine's own reading applies:

- `\D`, `\W` and `\S` **inside** a bracket expression (`[\S-]`): ECMA-262's complement has no
  form there; `\D` and `\W` mean the same in PCRE, `\S` does not count the Unicode spaces
  (U+00A0, U+2000 to U+200A, ...) as space.
- Characters beyond U+FFFF: PCRE counts one, the JavaScript engine under the transpiler two
  (`^.$` against an emoji) - unless the pattern has a `\p{...}`, which switches the transpiler
  to Unicode mode.
- `\p{...}` and `\P{...}`: the property names the engine knows; PCRE knows the short ones
  (`\p{L}`, `\p{Lu}`), not every long one ECMA-262 allows (`\p{Script=Greek}`).
- Lookbehind: PCRE takes only a fixed length.
- Below 7.55 (POSIX): no lookbehind, no lazy quantifiers, no named groups, no `\p{...}`; such a
  pattern fails the keyword with the engine's message.

**On 7.02** (the branch `702`) and up to 7.54 only POSIX is there: a translated pattern that
POSIX cannot read - lookbehind, lazy quantifiers, Unicode properties - makes the keyword fail
with a message that says so. A document is never reported valid because a pattern could not be
evaluated.

**Under the transpiler** (the unit tests and the test suite in the workflows) the regular
expressions run on the JavaScript engine. A pass there proves the translation, not PCRE: the
differences between PCRE and ECMA-262 are covered by the translation and by unit tests of the
translated pattern text, and they are listed here.

### No SAP API in the classes

What is system-specific (regular expressions, UTF-8, code points) goes through a copy of the
context class of [abap-util/technical-api](https://github.com/abap-util/technical-api), trimmed
to what is needed. The validator - everything outside `src/ui` - needs nothing else.

### The editor and the branches

The JSON Schema Editor is an abap2UI5 app in the package `src/ui` of this repository. It is the
only part that needs something installed first:
[abap2UI5](https://github.com/abap2UI5/abap2UI5), which it runs on, and
[headless-frontend](https://github.com/abap2UI5/headless-frontend), whose simulator
`z2ui5_cl_frontend_sim` its unit tests drive it with - without it the test include of the
editor does not compile. The validator never names the editor.

| Branch | Holds | Needs |
| --- | --- | --- |
| `main` | The validator and the editor | abap2UI5 for the editor, headless-frontend for its unit tests |
| `702` | `main` downported to 7.02 | As `main` |
| `main-non-ui` | The validator alone - `main` without `src/ui` | Nothing: abapGit installs it alone |
| `702-non-ui` | The validator alone, downported - `702` without `src/ui` | Nothing: abapGit installs it alone |

`main` runs on ABAP Cloud and on Standard ABAP from 7.50 on. The other three are generated
from it on every push - install them, do not commit to them.

**Install** with [abapGit](https://abapgit.org):

- the validator alone: this repository, branch `main-non-ui` (`702-non-ui` on a release
  before 7.50);
- the validator and the editor: [abap2UI5](https://github.com/abap2UI5/abap2UI5) 1.152.0 or
  later and [headless-frontend](https://github.com/abap2UI5/headless-frontend) first, then
  this repository, branch `main` (the branches `702` of all three on a release before 7.50).

**Start the editor** as any abap2UI5 app, with the class name in the address of the abap2UI5
service: `?app_start=zabaputil_cl_util_jsch_editor`.

- **Schema** and **document**: type each, or load a `.json` file with "Load schema" and
  "Load instance" (up to 10 MB). "Example" brings back the order the editor starts with.
- **Validate** lists every finding: the message, the place in the document, the keyword, the
  path through the schema. A schema or a document that is no JSON gives the error of the
  reader instead.
- **Save schema** and **Save instance** download what is on the screen, as `schema.json` and
  `instance.json`.

Nothing is stored in the system: both texts live in the session.

The demo above is the same app, built by the workflow `pages` from `web/`.

## Checked without an SAP system

- abaplint at 7.50, as ABAP Cloud and downported to 7.02; the ABAP Unit tests under the
  transpiler, as `main` ships and after the downport.
- The validator once more without the editor and without abap2UI5, as the branches
  `main-non-ui` and `702-non-ui` hold it.
- The editor: its view through the abap2UI5 linter against UI5 1.71, its unit tests in the
  transpiled abap2UI5 with the simulator of headless-frontend, and the built demo page in a
  browser.
- **The official [JSON Schema Test Suite](https://github.com/json-schema-org/JSON-Schema-Test-Suite)**
  runs in a workflow on every pull request, at a pinned commit, through the transpiled classes.
  The report counts per dialect and per file what passed, failed and was skipped, and why each
  skip. The files of the suite are not committed.

A green run proves that the code parses, lints and runs under the transpiler - not that a
system activates it.

## The test suite - the numbers

Measured with the JSON Schema Test Suite at commit
[`b529d5f`](https://github.com/json-schema-org/JSON-Schema-Test-Suite/tree/b529d5fbf5e200f4723c3a7f895ca1e8aeb07572)
(2026-12-16), through the transpiled classes. A draft is called supported only when every
mandatory test of it passes - **2020-12 is not, yet**.

| 2020-12 | Passed | Failed | Skipped |
| --- | ---: | ---: | ---: |
| Mandatory (`validation/tests/`) | 1181 | 128 | 863 |
| Optional (`validation/tests/optional/`) | 157 | 22 | 32 |

What fails, by file - each one a keyword of phase 3, not built yet:

| File | Failed | Why |
| --- | ---: | --- |
| unevaluatedProperties.json | 48 | `unevaluatedProperties` (3.2) |
| unevaluatedItems.json | 27 | `unevaluatedItems` (3.2) |
| dynamicRef.json | 18 | `$dynamicRef`, `$dynamicAnchor` (3.4) |
| anchor.json | 12 | `$anchor` (3.3) |
| dependentSchemas.json | 10 | `dependentSchemas` (3.1) |
| dependentRequired.json | 9 | `dependentRequired` (3.1) |
| id.json | 2 | a `$ref` to an `$anchor` (3.3) |
| not.json, ref.json | 1 each | `unevaluatedProperties` next to `not` and `$ref` (3.2) |
| optional: dependencies-compatibility.json | 14 | `dependentRequired`, `dependentSchemas` (3.1) |
| optional: non-schemas.json | 4 | `$anchor` (3.3) |
| optional: non-bmp-regex.json | 3 | a character beyond U+FFFF counts two under the transpiler's JavaScript engine - see "Regular expressions" |
| optional: dynamicRef.json | 1 | `$dynamicRef` (3.4) |

Skipped, with the reason: the test cases tagged `format-assertion` (810 mandatory, 26
optional - `format` is an annotation only until phase 5) and the test cases that register
other schemas through `externalSchemas` (53 mandatory, 6 optional - `register( )` comes with
3.5). The workflow `test_suite` writes the full report - every failure and every skip - into
its job summary on every pull request.

What runs under the transpiler proves the code there: the regular expressions run on the
JavaScript engine, not on PCRE (see above).

## The work of others

| What | Licence | How it is used |
| --- | --- | --- |
| JSON Schema Test Suite | MIT | Checked out at a pinned commit in a workflow and run; not committed. Small own cases go into the unit tests |
| The JSON Schema specification | its own terms | The keywords are written from the specification; its text is not copied |
| technical-api (the context class) | MIT | A trimmed, renamed copy, with its notice in `LICENSES-THIRD-PARTY.txt` |
| abap2UI5 | MIT | What the editor in `src/ui` runs on; installed beside this repository, not copied |
| headless-frontend | MIT | What the unit tests of the editor drive it with; installed beside this repository, not copied |
| The bootstrap of the browser demo (`web/`) | MIT | Adapted from app-pdf-form-editor and abap2UI5/browser-demo, with its notice in `web/LICENSE` |

## Not in scope

- **Fetching schemas over the network**: the caller registers the schemas a schema refers to.
- **Validating the schema itself against its meta-schema** in the first phases - a schema
  is assumed to be a valid schema, as the test suite assumes. An open question below.
- **Drafts before draft-07** (draft-04, draft-06): not planned.
- **Writing or changing JSON**: this is a validator, not a JSON library.

## Phases

0. **The repository**: build setup, workflows, the context class, licences, `AGENTS.md`.
1. **The core of 2020-12**: the JSON reader with exact numbers, the compiled schema, the
   keywords of validation and the applicators, `$ref` within one document, `$defs`, the result
   with instance and keyword locations.
2. **The test suite in a workflow**: the report for 2020-12 on every pull request, the numbers
   in this file.
3. **The rest of 2020-12**: `dependentSchemas`, `dependentRequired`, `unevaluatedProperties`,
   `unevaluatedItems`, `$anchor`, `$dynamicRef` and `$dynamicAnchor`, registered schemas, the
   meta-schemas.
4. **2019-09 and draft-07**: the differences of each dialect (`$recursiveRef`, `items` as an
   array, `additionalItems`, `dependencies`, `definitions`, `$ref` next to other keywords).
5. **`format`** as an optional assertion.
6. **The output formats** of the specification: flag, basic, detailed.
7. **Schema and ABAP type**: a schema generated from an ABAP type (structure, table, data
   element), and the reverse - an ABAP type description from a schema.
8. **JSONPath** (RFC 9535) queries on the same JSON reader, checked against its compliance
   test suite.
9. **Performance** on large documents and large schemas.
10. **Documentation**: this file turned from a plan into the documentation of what exists.
11. **The editor**: the abap2UI5 app in `src/ui`, the branches `main-non-ui` and `702-non-ui`
    without it, the demo in the browser. Done, beside the phases above.

## Open questions

- **Meta-schemas**: some tests refer to the meta-schema of a draft by its URI. Ship the
  meta-schemas inside a class (with their notice), or have the caller register them?
- **Validating the schema**: check a schema against its meta-schema in `create( )`, always,
  on request, or never?
- **Unicode properties** (`\p{L}`) in patterns: PCRE on ABAP knows them only when it runs in
  UTF mode - how far can a system be relied on, and what does POSIX get?
- **Output**: is `errors( )` with the three locations enough, or is the hierarchical
  "detailed" output of the specification needed early?
- **Duplicate member names** in a document: RFC 8259 leaves them open. Rejecting them (the
  plan) or taking the last one?

## License

MIT - see [LICENSE](LICENSE).
