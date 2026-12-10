---
status: implemented
branch: 006-pascalcase-module-files
---

# One module per file, named after the module

## Context

When `--main` is left out, `quint` uses the file's base name as the module name (`quint run --help`: "by default, computed from filename"). The lookup is case-sensitive. Our files are camelCase (`specs/birthdayBook.qnt`) and our modules are PascalCase (`BirthdayBook`), so `quint run specs/birthdayBook.qnt` fails with `QNT405 Main module birthdayBook not found`. `make run` fails today for this reason.

Renaming the files alone is not enough. A spec's main module has `const`s with no values, so running it fails with `QNT500 Uninitialized const names`. The module you can run is the instance, which today sits in the same file (`BirthdayBookInstance` in `birthdayBook.qnt`). Every `run` and `check` would still need `--main`.

**Goal:** every generated `.qnt` holds exactly one module, and the file is named after that module. Then `quint run`, `quint test` and `quint typecheck` work on any file with no `--main`, inside or outside make. The Makefile's `--main` plumbing goes away.

**Evidence level.**
- The default from the file name: confirmed, from the CLI help and the QNT405 error.
- When a file holds a single module, `quint test` used that module even though the name didn't match. I saw this, but it isn't documented, so this plan doesn't rely on it.

## The new file layout

The `.md` files are renamed to PascalCase as well. A spec's name is now the name of its main module, which is also the `SPEC=` value. lmt already writes several files from one `.md` (the `...Tests.qnt` fences), so a split only changes the path on each fence.

| Spec (`specs/`) | Generated files (`specs/`, one module each) |
|---|---|
| `BirthdayBook.md` | `BirthdayBook.qnt`, `BirthdayBookInstance.qnt`, `BirthdayBookTests.qnt` |
| `BirthdayBookGapsFixed.md` | `TestNames.qnt`, `BirthdayBookLiteral.qnt` |
| `BirthdayBookDesign.md` | `BirthdayBookDesign.qnt`, `BirthdayBookSmall.qnt`, `BirthdayBookZ.qnt`, `BirthdayBookDesignTests.qnt` |

`BirthdayBookGapsFixed.md` has no module of that name. That's fine: the spec name and the generated file names no longer have to match.

## Steps

### 1. Rename the specs (commit: `refactor: PascalCase spec file names`)

- `git mv` the three `.md` files. APFS is case-insensitive (`core.ignorecase=true`), so a case-only rename needs care: use `git mv` and check `git status` shows a rename, not a delete and an add.
- Run `make clean` first, or delete the camelCase `.qnt` files by hand. On a case-insensitive disk, `birthdayBook.qnt` and `BirthdayBook.qnt` are the same file, and stale outputs would hide mistakes.

### 2. Split the fences and fix the imports (same commit as step 3, so the build never breaks)

In each `.md`, change every fence path and every import:

- **Instance fences** get their own file: `quint specs/BirthdayBookInstance.qnt`, `specs/BirthdayBookSmall.qnt`, `specs/BirthdayBookZ.qnt` (one fence each, splitting the current `## Instances` fence in `BirthdayBookDesign.md`), plus `specs/TestNames.qnt` and `specs/BirthdayBookLiteral.qnt`.
- **Imports that relied on sharing a file** now need `from`:
  - `BirthdayBookInstance`: `import BirthdayBook(...).* from "./BirthdayBook"`
  - `BirthdayBookSmall`, `BirthdayBookZ`: `from "./BirthdayBookDesign"`
  - `BirthdayBookLiteral`: `import TestNames.* from "./TestNames"`
- **Existing `from` paths** change case: `"./birthdayBook"` becomes `"./BirthdayBook"` (in `BirthdayBookTests` and `BirthdayBookLiteral`), and `"./birthdayBookDesign"` becomes `"./BirthdayBookDesign"`.

### 3. Makefile: generated files come from the fences, with no `--main` (commit: `build: one module per file, no --main`)

- **Generated files:** for each `specs/*.md`, list the `quint specs/<X>.qnt` fence paths with `sed`, and create the rule `<outputs>: <spec>.md ; $(LMT) $<` with `$(foreach …$(eval …))`. This replaces the two pattern rules (`%Tests.qnt: %.md` and `%.qnt: %.md`), which can't map `BirthdayBookInstance.qnt` back to `BirthdayBook.md`. macOS ships GNU Make 3.81, which has no grouped targets (`&:`). lmt may therefore run more than once per spec. It's idempotent, so that's harmless.
- **One default instance per spec**, replacing `CHECK_MAIN_*`: `INSTANCE_BirthdayBook := BirthdayBookInstance`, `INSTANCE_BirthdayBookGapsFixed := BirthdayBookLiteral`, `INSTANCE_BirthdayBookDesign := BirthdayBookSmall`. `MAIN=` still overrides it, but now it picks the file: `make check SPEC=BirthdayBookDesign MAIN=BirthdayBookZ` runs `specs/BirthdayBookZ.qnt`.
- **`check`** runs `quint run specs/$(instance).qnt` with the `INIT`/`STEP`/`MAX_STEPS`/`MAX_SAMPLES`/`INV` flags it has today. The per-spec settings are renamed to the PascalCase spec names (`CHECK_STEP_BirthdayBookGapsFixed`, `CHECK_MAX_STEPS_BirthdayBookGapsFixed`).
- **`run`** runs each spec's instance file. With no `SPEC=`, that's every spec.
- **`test`** runs every generated `*Tests.qnt`, plus the files named in `TEST_FILES_<spec>`, for specs whose tests sit inside another module (`TEST_FILES_BirthdayBookGapsFixed := BirthdayBookLiteral`). This replaces `TEST_MAINS_*` and `IN_MODULE_TESTS`.
- **Removed:** `MAIN_FLAG`, every `--main`, `CHECK_MAIN_*` and `TEST_MAINS_*`.
- **Header comments** are updated: the usage examples (`SPEC=BirthdayBook`) and the file layout rule ("one module per file, named after the module").

### 4. Docs (commit: `docs: PascalCase spec names and one module per file`)

- **The three specs:**
  - "Generated file:" lines.
  - `make check SPEC=…` and `make test SPEC=…` mentions.
  - The cross-links between specs (`birthdayBook.md` → `BirthdayBook.md`).
  - `BirthdayBookGapsFixed.md` line 23 (it says the file "holds two modules"), which now names the two files.
- **`README.md`:** the series table links and `make check SPEC=BirthdayBook`.
- **`AGENTS.md`:** add one line under Workflow: "Each generated `.qnt` holds one module and is named after it, so `quint` needs no `--main`."

### 5. Plan status

Set this file's `status:` to `implemented` and commit it.

## Out of scope (follow-ups)

- **`specs/controllers*.qnt`:** these are leftovers, git-ignored, with no `.md` that produces them (they come from branches `002` and `003`). They hold 5 modules. Delete them locally, or give them the same layout when that work comes back.
- **`BirthdayBookGapsFixed.md` line 51:** it says the 101 test names are copied because one spec's tests can't import another's module. Now that `TestNames.qnt` is its own file, `BirthdayBookTests` could import it. That's a change to the spec's content, so it isn't part of this rename.
- **`005-devcontainer` is not merged:** its README adds a Codespaces section, and `post-create.sh` runs `make typecheck` and `make test`. Both still work after this change, but expect a small README conflict when merging, whichever branch merges second.
- **The stash:** `stash@{0}` ("main_of Makefile fix") is replaced by this plan. Drop it once this branch lands.

## Verification

Run from the repo root, after `make clean`:

1. `make typecheck`: every generated file typechecks. `ls specs/*.qnt` shows exactly the 9 files in the table above.
2. `grep -c '^module' specs/*.qnt`: every file gives 1.
3. `make test`: the same counts as before: 8 (`BirthdayBookTests`), 9 (`BirthdayBookDesignTests`), 2 (`BirthdayBookLiteral`).
4. `make run`: no violations in any of the three instances. `BirthdayBookLiteral` gives the same "no trace reached bookFull" warning as before, because plain `run` doesn't set the 300 steps.
5. `make check SPEC=BirthdayBookGapsFixed`: the same result as on `main` with `SPEC=birthdayBookGapsFixed`, and `make check SPEC=BirthdayBookDesign MAIN=BirthdayBookZ` runs the Z-sized instance.
6. Without make, and with no `--main`: `quint run specs/BirthdayBookInstance.qnt`, `quint test specs/BirthdayBookTests.qnt` and `quint test specs/BirthdayBookLiteral.qnt` all succeed.
7. `grep -rn -- '--main' Makefile` gives nothing. `grep -rn 'birthdayBook[A-Za-z]*\.\(md\|qnt\)\|"\./birthdayBook' specs README.md AGENTS.md Makefile` gives nothing.
8. Render-check: the README and spec cross-links resolve (open them in the VS Code preview).
