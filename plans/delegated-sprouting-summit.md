---
status: implemented
branch: birthday-example
---

# Plan: write `specs/birthdayBookGapsFixed.md` (Part 2)

## Context

Part 1 (`specs/birthdayBook.md`) is a faithful Quint translation of the CW2 Z Birthday Book (`docs/newbirthdayBookCW2.tex`). It is Diátaxis reference. Along the way we found places where the Z hides or leaves out behaviour, or where the two tools differ. Ricky wants a second document that shows those gaps, shows why Quint helps (and where it doesn't), and fixes what can be fixed. It should also show his understanding.

`specs/birthdayBookGapsFixed.md` currently holds a stale copy of the old spec, with the moved "State diagram" (literal translation, Overfull state) appended at the end. It will be rewritten. The state diagram section is kept and reused.

Doc type: **Diátaxis explanation**: understanding why, not lookup. The Quint is built by **importing** `BirthdayBook`, not copying it, so fixes to Part 1 flow through.

## Prototyped already (scratch, all passed)

- An importing module can define a literal `addBirthdayLiteral` (no capacity guard). A 101-name test fills past 100, and `capacityInv` is false afterwards.
- An importing module can add a new `var report` and reuse the base actions as `all { addBirthday(n, d), report' = Ok }`.
- Importing modules **inherit** the base `invariant`s and `observation`s. Quint checks them automatically there too.
- **Key demo:** with the literal add and 101 names, `quint run` (1000 runs × 300 steps) prints `No violation found`. Only an observation `bookFull` at 0% warns. The bug is real (the test proves it), but random simulation can't reach it.

## Document structure

Each gap section follows the same shape: **What the Z says → What a literal Quint translation does → What Quint shows → The fix (or the limit)**. Each section cites `.tex` line numbers and links back to sections of `birthdayBook.md`. Paragraphs stay one line each, terms are defined before they are used, and an intro states what the doc is and points to Part 1.

1. **Intro.** What this document is, what's assumed (Part 1 read), and a summary table of the gaps, each marked *hidden in Z* / *missing from Z* / *tool limit*.
2. **Gap 1: the hidden capacity precondition** (module `BirthdayBookLiteral`)
   - `AddBirthday` has no capacity line, and `ΔBirthdayBook` implies one (`pre AddBirthday`).
   - The literal translation `addBirthdayLiteral` allows Overfull. The moved state diagram goes here (before), with a short "after" note (Part 1's guard removes Overfull).
   - Test: same 101 adds. Literal: succeeds, and `capacityInv` is false. Part 1: refused (`addToFullBookFailsTest`).
   - Fix = Part 1's explicit guard. Explains why Part 1 includes it.
3. **Gap 2: what random simulation can't find** (module `BirthdayBookSimulationLimit`: 101 names, literal step, `observation bookFull`)
   - `make check` output: "No violation found" + `bookFull` 0% warning.
   - Why: random add/delete settles around half full. Small-scope hypothesis (heuristic, not a guarantee).
   - Fix: written tests reach the state (Gap 1's test). Lesson: an observation at 0% means "untested", not "safe".
4. **Gap 3: behaviour the Z doesn't specify** (module `BirthdayBookReports`). Clearly marked **beyond the Z**.
   - CW2 operations simply don't apply outside their preconditions. The user gets no feedback.
   - The classic robust birthday book (Spivey, *The Z Notation: A Reference Manual*) adds a `REPORT` output (`ok`, `already_known`, `not_known`). CW2 also needs `book_full`.
   - Quint: `type Report = Ok | AlreadyKnown | NotKnown | BookFull`, `var report`, total actions `addBirthdayRobust` and `deleteBirthdayRobust` (base action + `report' = Ok`, or an error case that leaves the book unchanged and sets `report`), and its own `init`/`step`.
   - Invariant: an error report means the book is unchanged (checked as a step property in tests, since state invariants can't see the previous state). Observations: `Ok`, `AlreadyKnown` and `NotKnown` are reached. `BookFull` is unreachable by simulation (Gap 2), so it's covered by a test.
5. **Smaller differences** (prose + table, no module): the redundant `Invariant` schema (true by type); Z's domain subtraction vs Quint rebuilding the map; Z precondition calculation vs Quint observations.
6. **Proof vs sampling** (prose): Z-EVES can prove for all values at `maxentries = 100`. `quint run` samples a small instance. `quint verify` and inductive invariants are mentioned as next steps, **not run** (per the Quint skill, only when asked).

## Quint layout

- `specs/birthdayBookGapsFixed.qnt`: three modules, each `import BirthdayBook(names = …, dates = …)` from `./birthdayBook`.
- `specs/birthdayBookGapsFixedTests.qnt`: tests for Gaps 1 and 3.
- 101 names: Gap 2 needs them as a `Set` for `names`; the tests need them as a `List` (`testNames`, same pattern as Part 1). Quint has no int→string conversion, so the list is written out (generated once). The duplication with Part 1's `testNames` is noted in the doc.

**Risks to resolve first (prototype before writing prose):**
- **Name clash:** `.*` imports bring the base `step`/`init` with them, so each module needs differently named actions plus `--init`/`--step` flags, or a qualified import (`import … as B`). If qualified imports drop the automatic invariant checking, use the renamed-actions route.
- **Tests across modules:** `quint test` runs one main module. Preferred: one tests module importing the gap modules qualified. Fallback: `run` tests inside each gap module, with the Makefile `test` target looping over a per-spec list of mains.

## Makefile

- `CHECK_MAIN_birthdayBookGapsFixed := BirthdayBookSimulationLimit` (the demo `make check SPEC=birthdayBookGapsFixed` should show).
- If modules need non-default init/step: add optional `INIT=`/`STEP=` to `check`, with per-spec defaults (`CHECK_STEP_<spec>`), the same pattern as `CHECK_MAIN_<spec>`.
- If the test fallback is needed: `TEST_MAINS_<spec>` list for `make test`.

## Not changing

- `specs/birthdayBook.md`. The only exception is a link from its intro / `addBirthday` notes to the new GapsFixed section anchors, once they exist.

## Verification

- `make typecheck SPEC=birthdayBookGapsFixed` and `make typecheck SPEC=birthdayBook`
- `make test SPEC=birthdayBookGapsFixed`: Gap 1 literal-overfill test passes; Gap 3 report tests pass (including `BookFull` via 100 adds)
- `make check SPEC=birthdayBookGapsFixed`: shows the Gap 2 warning (`bookFull` 0%, no violation)
- `make check`/`make test SPEC=birthdayBook` unchanged (8 tests, invariants and observations)
- Each new test proven to have teeth (break the guard or report on a scratch copy, test fails)
- Render-check any Mermaid diagram in Chrome before claiming done; screenshot to `screenshots/`
- Update this plan's `status` to `implemented` when done

## Implementation notes

- **Name clash:** qualified imports (`import … as B`) dropped automatic invariant/observation checking, so the renamed-actions route was used (`stepLiteral`, `initReports`, `stepReports`) with new optional `INIT=`/`STEP=` in `make check` and per-spec `CHECK_INIT_<spec>`/`CHECK_STEP_<spec>` defaults.
- **Tests across modules:** a tests module cannot see names a gap module imported with `.*`, so the fallback was used: `run` tests at the bottom of each gap module, and `TEST_MAINS_<spec>` in the Makefile.
- **Two gap modules, not three:** Gaps 1 and 2 share the literal action, so both live in `BirthdayBookLiteral`. A shared `TestNames` module (same file) holds the 101 names, as a list and as a set via `foldl`.
- Removed stale generated stubs `specs/birthdayBookGapsFixedTests.qnt` and `specs/birthdayBookGapsTests.qnt` (git-ignored, no longer produced by any fence).
