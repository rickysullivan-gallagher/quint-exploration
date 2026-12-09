---
status: implemented
branch: 001-birthday-book
---

# Plan: Part 3: a Quint-native Birthday Book design (`specs/birthdayBookDesign.md`)

## Context

Part 1 (`specs/birthdayBook.md`) translates the CW2 Z faithfully, so it is constrained by it: `maxEntries` is a `pure val` fixed at 100, `known` duplicates `dom birthday`, failed operations give no feedback, and full-book tests need 101 hand-written names. Part 2 (`specs/birthdayBookGapsFixed.md`) explains those gaps but imports Part 1, so it cannot change them (an importer can't override a `pure val`).

Ricky wants a third spec that keeps **all the ideas of the Z** but is designed the way you would write it in Quint from scratch, using more of what Quint can do. It **stands on its own**: no imports from Part 1 or Part 2.

Previous plan (Part 2) is committed as `e8a8d2c`. This file now holds the Part 3 plan.

## Design

Same ideas as the Z: a book of names and dates, a capacity limit, add and delete with the same preconditions. Differences, each a Quint strength:

| Choice | Part 1 (faithful) | Part 3 (Quint-native) | Why |
|---|---|---|---|
| Capacity | `pure val maxEntries = 100` | `const maxEntries: int` | Small instances reach a full book in simulation. The Z's 100 lives in an instance. |
| State | `known` + `birthday` | `var book: NAME -> DATE` only; `val known = book.keys()` | One source of truth. `known = dom birthday` holds by construction, so no invariant needed. |
| Guards | Inline in actions | `pure def canAdd(book, name, limit)`, `canDelete(book, name)` | Testable with any values, no `init` needed. Reads like `pre AddBirthday`. |
| Failure | Operation doesn't apply | `type Report = Ok \| AlreadyKnown \| NotKnown \| BookFull`, `var report` | Every input gets a result (the `Report` pattern from `docs/cw3a.tex`, lines 353–357, 422–425). |
| Operations | Partial | Total: `add = any { addOk, addAlreadyKnown, addBookFull }`, `delete = any { deleteOk, deleteNotKnown }`. Each outcome is its own guarded action. | The Quint modelling skill's guidance: model a failure as its own guarded action, not a fallback. |
| Full-book tests | 101-name list | Small instance (`maxEntries = 2`) | No name list needed. |

## Document (reference, module-area sections, define-before-use)

`specs/birthdayBookDesign.md` → `specs/birthdayBookDesign.qnt` (module `BirthdayBookDesign` + instances), `specs/birthdayBookDesignTests.qnt`.

1. **Intro.** What it is, how it relates to Parts 1–2, and the table above (short form).
2. **Module outline.**
3. **Types.** `NAME`, `DATE`, `Report` (sum type).
4. **Constants.** `maxEntries`, `names`, `dates` (all `const`).
5. **State.** `book`, `report`; derived `val known`.
6. **Functions.** `canAdd`, `canDelete`, `withEntry`, `withoutEntry` (the key-removal idiom).
7. **Invariants.** `capacityInv`; `bookFullReportInv` (`report == BookFull` implies the book is full).
8. **Observations.** Every report reached, including `BookFull`; `bookFull` state reached.
9. **Actions.** `init`; outcome actions; total `addBirthday`/`deleteBirthday`. Table: outcome → guard → book → report.
10. **Step.** The `nondet` name/date, then `any { addBirthday, deleteBirthday }`. Plain-English flowchart (render-checked).
11. **State diagram.** Empty → Partial → Full, with no Overfull state; failed operations loop back with their report (render-checked).
12. **Instances.** `BirthdayBookSmall` (`maxEntries = 2`, 3 names, 3 dates) as the default for `make check`; `BirthdayBookZ` (`maxEntries = 100`, the Z value; can't fill with 3 names, which is stated plainly).
13. **Tests.** The pure-function tests (`canAdd` at a limit of 2, etc.), the action and report tests (each error leaves the book unchanged, checked on both `book` and `report`), and an assumptions test (`maxEntries >= 0`, the instance has more names than `maxEntries`). Each "refused" or "error" test is proven to have teeth.
14. **From the Z.** A table mapping each Z item (`docs/newbirthdayBookCW2.tex` lines) to where its idea lives here.

No temporal properties (the Z states none). Paragraphs are one line each.

## Makefile

- `CHECK_MAIN_birthdayBookDesign := BirthdayBookSmall`. The Tests file follows the `<name>Tests.qnt` convention, so `make test` picks it up with no change.

## Not changing

- Parts 1 and 2. Optional, after review: one-line pointers from GapsFixed Gaps 2 and 3 to Part 3.

## Verification

- `make typecheck`, `make test`, `make check` for `SPEC=birthdayBookDesign`. Every observation should be above 0%, with no warning (including `BookFull`). All traces run full length (operations are total).
- Mutation checks on scratch copies: remove each guard and each error case in turn, and confirm a test fails.
- Render both Mermaid diagrams in Chrome; screenshots to `screenshots/`.
- Parts 1 and 2 unchanged: `make test` and `make check` for both specs still pass.
- Set this plan's `status` to `implemented`.
