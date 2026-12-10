# Birthday Book: Gaps Between the Z and Quint

This document explains the gaps found while translating the Birthday Book Z specification (`docs/newbirthdayBookCW2.tex`) into Quint. Each gap is shown in runnable Quint, with what Quint reveals and how the gap is fixed, or why it can't be.

It builds on `birthdayBook.md`, the faithful translation, and assumes you have read it. The Quint here imports the `BirthdayBook` module from that file, so it always uses the same definitions.

[`birthdayBookDesign.md`](birthdayBookDesign.md) goes one step further: a standalone Quint design of the same birthday book that builds in the fixes for Gaps 1 and 2.

## Summary

| Gap | Kind | Fixed by |
|---|---|---|
| [1. The hidden capacity precondition](#gap-1-the-hidden-capacity-precondition) | Hidden in the Z | An explicit guard in `addBirthday` (already in `birthdayBook.md`) |
| [2. What random simulation can't find](#gap-2-what-random-simulation-cant-find) | Tool limit | Written tests that reach the state directly |
| [3. Smaller differences](#3-smaller-differences) | Notation and checking | Nothing to fix: worth knowing |

- **Hidden in the Z:** the Z specifies it, but not where a reader would look.
- **Missing from the Z:** the Z says nothing about it.
- **Tool limit:** a limit of how the Quint model is checked, not of the specification.

## Shared test names

Generated file: `specs/birthdayBookGapsFixed.qnt`. It holds two modules: `TestNames` and `BirthdayBookLiteral` (Gaps 1 and 2).

Gap 1 needs a full book: `maxEntries` (100) different names, plus one more. Quint has no way to turn a number into a string, so the names are written out once, in their own module, which `BirthdayBookLiteral` imports.

```quint specs/TestNames.qnt +=
module TestNames {
    // maxEntries + 1 distinct names: enough to fill the book and try one more.
    pure val testNames: List[str] = [
    "n000", "n001", "n002", "n003", "n004", "n005", "n006", "n007", "n008", "n009",
    "n010", "n011", "n012", "n013", "n014", "n015", "n016", "n017", "n018", "n019",
    "n020", "n021", "n022", "n023", "n024", "n025", "n026", "n027", "n028", "n029",
    "n030", "n031", "n032", "n033", "n034", "n035", "n036", "n037", "n038", "n039",
    "n040", "n041", "n042", "n043", "n044", "n045", "n046", "n047", "n048", "n049",
    "n050", "n051", "n052", "n053", "n054", "n055", "n056", "n057", "n058", "n059",
    "n060", "n061", "n062", "n063", "n064", "n065", "n066", "n067", "n068", "n069",
    "n070", "n071", "n072", "n073", "n074", "n075", "n076", "n077", "n078", "n079",
    "n080", "n081", "n082", "n083", "n084", "n085", "n086", "n087", "n088", "n089",
    "n090", "n091", "n092", "n093", "n094", "n095", "n096", "n097", "n098", "n099",
    "n100",
    ]

    // The same names as a set, for a module's `names` constant.
    pure val testNameSet: Set[str] = testNames.foldl(Set(), (acc, n) => acc.union(Set(n)))
}
```

- `testNames` is a list, so a test can pick the name for step `i` with `testNames[i]`.
- `testNameSet` turns the list into a set with `foldl`, which visits each element in order and adds it to the result.
- `birthdayBook.md` has its own copy of this list in its tests. A module in one generated file cannot be imported by another spec's tests without making the two specs depend on each other, so the list is repeated.

## Gap 1: The hidden capacity precondition

### What the Z says

`AddBirthday` (`docs/newbirthdayBookCW2.tex`, lines 37–44) has one precondition written down:

```
name? ∉ known
```

It also includes `ΔBirthdayBook`. In Z, `Δ` means both the before-state and the after-state satisfy the `BirthdayBook` schema, and that schema includes `#known ≤ maxentries` (line 26). Adding a name increases `#known` by one, so `AddBirthday` can only apply when `#known < maxentries`. That precondition is real, but no line of `AddBirthday` states it. A reader has to calculate it.

### What a literal translation does

Translating only the lines written in `AddBirthday` gives an action with no capacity check. This module defines that literal version next to the guarded one from `birthdayBook.md`.

```quint specs/BirthdayBookLiteral.qnt +=
module BirthdayBookLiteral {
    import TestNames.* from "./TestNames"
    import BirthdayBook(names = testNameSet, dates = Set(1, 2, 3)).* from "./BirthdayBook"

    <<<literal action>>>

    <<<literal step>>>

    <<<literal observations>>>

    <<<literal tests>>>
}
```

The module uses all 101 test names as `names`, so the book can, in principle, overfill.

```quint "literal action"
/// AddBirthday translated line by line: no capacity guard.
action addBirthdayLiteral(name: NAME, date: DATE): bool = all {
    not(known.contains(name)),
    known' = known.union(Set(name)),
    birthday' = birthday.put(name, date),
}
```

Compared with `addBirthday` in `birthdayBook.md`, the only difference is the missing line `known.size() < maxEntries`.

### What Quint shows

Without the guard, the book can hold more than `maxEntries` names:

```mermaid
stateDiagram-v2
    direction LR
    [*] --> Empty: init
    Empty --> Partial: add
    Partial --> Partial: add, delete
    Partial --> Full: add last slot
    Partial --> Empty: delete last name
    Full --> Partial: delete
    Full --> Overfull: add
    Overfull --> Overfull: add, delete
    Overfull --> Full: delete
    classDef bad fill:#fdd,stroke:#c00,color:#900
    class Overfull bad
```

| State | `known.size()` | `capacityInv` |
|---|---|---|
| Empty | 0 | holds |
| Partial | 1 to `maxEntries - 1` | holds |
| Full | `maxEntries` | holds |
| Overfull | more than `maxEntries` | **violated** |

- Each box is a group of states: every book with that many names.
- `add` is `addBirthdayLiteral`, and `delete` is `deleteBirthday`. The guards `name ∉ known` and `name ∈ known` are left out, because they do not change which box the book moves to.
- The Z has no Overfull state: `ΔBirthdayBook` rules out the arrow `Full --> Overfull`. The literal translation lets it through.

Two tests run the same 101 adds, one against each version:

```quint "literal tests"
/// The literal translation accepts a 101st name, breaking capacityInv.
run literalOverfillsTest = {
    init
        .then(maxEntries.reps(i => addBirthdayLiteral(testNames[i], 1)))
        .then(addBirthdayLiteral(testNames[maxEntries], 1))
        .expect(and {
            known.size() == maxEntries + 1,
            not(capacityInv),
        })
}

/// The guarded addBirthday from birthdayBook.md refuses the 101st name.
run guardedRefusesTest = {
    init
        .then(maxEntries.reps(i => addBirthday(testNames[i], 1)))
        .then(addBirthday(testNames[maxEntries], 1))
        .fail()
}
```

| Test | Action | 101st add | Result |
|---|---|---|---|
| `literalOverfillsTest` | `addBirthdayLiteral` | accepted | 101 names, `capacityInv` is false |
| `guardedRefusesTest` | `addBirthday` | refused | the book stays at 100 |

### The fix

The fix is the guard `known.size() < maxEntries` in `addBirthday`, already part of `birthdayBook.md` (see its `addBirthday` notes). It does not change the Z's meaning. It writes down the precondition the Z implies, because Quint has no implicit preconditions: an action's only preconditions are the guards written in it.

The gap is in the Z's presentation, not its correctness. The Z is right. But the rule that the book refuses a 101st name appears nowhere in `AddBirthday`, and a literal translation silently drops it.

## Gap 2: What random simulation can't find

### The problem

`literalOverfillsTest` proves the literal translation has a bug. The next question is whether random simulation, the main way `birthdayBook.md` is checked, would have found it.

This step uses the literal action, with the same 101 names, and an observation that the book can be full:

```quint "literal step"
action stepLiteral = {
    nondet name = names.oneOf()
    nondet date = dates.oneOf()
    any {
        addBirthdayLiteral(name, date),
        deleteBirthday(name),
    }
}
```

```quint "literal observations"
observation bookFull = known.size() == maxEntries
```

### What Quint shows

`make check SPEC=birthdayBookGapsFixed` runs this module with `stepLiteral` and 300 steps per trace. That is long enough for a trace to fill the book and overfill it: 101 adds would do it. The result of one run, 10,000 traces:

```
[warning] No violation found, but no trace reached bookFull
Checked invariants: capacityInv, birthdayInv
Trace length statistics: max=301, min=301, average=301.00
bookFull was observed in 0 trace(s) out of 10000 explored (0.00%)
```

Every trace ran all 300 steps, and none reached a full book. The model has a real bug, and the simulator finds no violation.

### Why

- At each step the simulator picks a name at random from the 101. If the name is not in the book, only the add can happen. If it is, only the delete can happen. So the fuller the book, the more likely the step is a delete. The book settles around half full, and reaching 100 names would need almost every pick to land on one of the few names still missing.
- `capacityInv` can only fail in a state the simulator never visits, so it is never seen to fail.
- The `bookFull` observation is what gives it away. An observation at 0% means that state was never reached, so nothing about it was tested. Quint prints a warning instead of `[ok]` for this reason.

### The fix

The fix is a written test that drives the model to the state directly, as `literalOverfillsTest` does. Random simulation is good at finding behaviour nobody thought of. A written test reaches a specific state that random choices are very unlikely to reach.

The same limit applies to `birthdayBook.md`: its instance has 3 names, so simulation never gets near a full book, and only its capacity tests reach one.

A common heuristic in formal methods, the small scope hypothesis, says that most bugs show up in small instances. (No source for it in this repository: it is general background, not taken from the coursework.) Here a smaller `maxEntries` would let simulation reach a full book. But `maxEntries` is fixed at 100 by the Z, so the model keeps it and relies on tests. The heuristic is a rule of thumb, not a guarantee.

[`birthdayBookDesign.md`](birthdayBookDesign.md) is not bound by the Z's value. It makes `maxEntries` a `const`, and its instance with `maxEntries = 2` reaches a full book in most simulation runs. Remove its capacity guard and simulation finds the violation almost immediately.

## 3. Smaller differences

Not gaps in the specification, but places where the two notations differ in ways that matter when reading or writing either one.

| Z | Quint | Topic | Which is better here |
|---|---|---|---|
| States that `birthday` is functional. Already implied by `birthday : NAME ⇸ DATE`, so it is redundant. | A map holds one value per key, so the property holds by type and needs no check. | `Invariant` schema (lines 55–59) | Equal: both make it automatic. The Z schema adds nothing. |
| Built-in operators: `birthday \ {name? ↦ birthday(name?)}`, or domain subtraction `{name?} ⩤ birthday`. | No operator. `deleteBirthday` rebuilds the map from every key except the name. | Removing a map entry | Z: shorter and closer to the intent. |
| Precondition calculation (`pre AddBirthday`): a derivation by hand or with a tool. The Z birthday book has none; the Security System (`docs/cw3a.tex`, lines 542–576) shows one. | Observations (`addPossible`, `deletePossible`): counted on every simulation run. | Can each operation happen? | Quint for quick feedback, Z for certainty. |
| Can be implicit, through `Δ` and the state schema. | Always explicit, as guards. | Preconditions | Quint for readers. Z for brevity. See [Gap 1](#gap-1-the-hidden-capacity-precondition). |
