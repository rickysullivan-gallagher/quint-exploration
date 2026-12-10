# Birthday Book: A Quint-Native Design

A birthday book specified directly in Quint. It keeps every idea of the Birthday Book Z specification (`docs/newbirthdayBookCW2.tex`): a book of names and dates, a capacity limit, and add and delete operations with the same preconditions. It is designed the way you would write it in Quint from scratch, not translated line by line.

This document is reference. It stands on its own: it does not import [`BirthdayBook.md`](BirthdayBook.md) (the faithful translation) or [`BirthdayBookGapsFixed.md`](BirthdayBookGapsFixed.md) (the gaps between the Z and Quint).

| Choice | Faithful translation | This design |
|---|---|---|
| Capacity | `pure val maxEntries = 100` | `const maxEntries`, so small instances can reach a full book |
| State | `known` and `birthday` | `book` only. `known` is derived from it. |
| Guards | Inline in each action | `pure def`s, testable with any values |
| Full-book tests | A list of 101 names | An instance with `maxEntries = 2` |

The [From the Z](#from-the-z) section at the end maps each part of the Z to where its idea lives here.

## Module outline

Generated file: `specs/BirthdayBookDesign.qnt`. Each `<<<area>>>` is filled in by a section below.

```quint specs/BirthdayBookDesign.qnt +=
module BirthdayBookDesign {

    <<<types>>>

    <<<constants>>>

    <<<state>>>

    <<<functions>>>

    <<<invariants>>>

    <<<observations>>>

    <<<actions>>>

    <<<step>>>

}
```

## Types

```quint "types"
//Types
type NAME = str
type DATE = int
```

Names and dates are only compared for equality. Type names are uppercase, as in the Z, which sets them apart from lowercase constants and variables such as `names` and `book`.

## Constants

```quint "constants"
//Constants
const maxEntries: int
const names: Set[NAME]
const dates: Set[DATE]

assume maxEntriesNat = maxEntries >= 0
```

| Definition | Meaning |
|---|---|
| `maxEntries` | The most names the book can hold. |
| `names`, `dates` | The values the simulator chooses from. |
| `maxEntriesNat` | An assumption: `maxEntries` is not negative. |

Notes:

- An instance supplies the values of the `const`s (see [Instances](#instances)). A small `maxEntries` lets random simulation reach a full book.
- `maxEntriesNat` restores the Z's `maxentries : ℕ`, since Quint has no natural-number type. `quint run` does not enforce it.

## State

```quint "state" +=
//State
var book: NAME -> DATE

val known: Set[NAME] = book.keys()
```

`book` holds each known name and its birthday. `known` is computed from it, so `known = dom birthday` holds by construction and needs no invariant.

## Functions

```quint "functions"
//Functions
/// Can `name` be added to `b` with capacity `limit`?
pure def canAdd(b: NAME -> DATE, name: NAME, limit: int): bool =
    not(b.keys().contains(name)) and b.keys().size() < limit

/// Can `name` be deleted from `b`?
pure def canDelete(b: NAME -> DATE, name: NAME): bool =
    b.keys().contains(name)

/// `b` with `name` added on `date`.
pure def withEntry(b: NAME -> DATE, name: NAME, date: DATE): NAME -> DATE =
    b.put(name, date)

/// `b` without `name`.
pure def withoutEntry(b: NAME -> DATE, name: NAME): NAME -> DATE =
    b.keys().exclude(Set(name)).mapBy(n => b.get(n))
```

Notes:

- The guards (`canAdd`, `canDelete`) say when an operation can happen. The updates (`withEntry`, `withoutEntry`) say what it does. All four are `pure`, so tests call them with any book and any limit.
- Quint has no operator that removes a key from a map, so `withoutEntry` rebuilds the map without `name`.

## Invariants

```quint "invariants"
//Invariants
invariant capacityInv = known.size() <= maxEntries
```

The book never holds more than `maxEntries` names.

## Observations

```quint "observations"
//Observations
observation bookFull = known.size() == maxEntries
```

The book can fill up. Reaching it also shows that `addBirthday` can happen, and, since a full book is not empty, that `deleteBirthday` can too.

## Actions

```quint "actions"
//Actions
action init = all {
    book' = Map(),
}

action addBirthday(name: NAME, date: DATE): bool = all {
    canAdd(book, name, maxEntries),
    book' = withEntry(book, name, date),
}

action deleteBirthday(name: NAME): bool = all {
    canDelete(book, name),
    book' = withoutEntry(book, name),
}
```

| Action | Can happen when | Effect |
|---|---|---|
| `init` | always | empty book |
| `addBirthday` | the name is new and the book has room | name added with its date |
| `deleteBirthday` | the name is in the book | name removed |

When its guard is false, an action cannot happen, as in the Z.

## Step

```quint "step"
//Step
action step = {
    nondet name = names.oneOf()
    nondet date = dates.oneOf()
    any {
        addBirthday(name, date),
        deleteBirthday(name),
    }
}
```

Each step picks any name and date, then tries one of the two actions. A choice whose guard is false cannot be taken.

```mermaid
stateDiagram-v2
    direction LR
    [*] --> Empty: init
    Empty --> Partial: add
    Partial --> Partial: add, delete
    Partial --> Full: add, last slot
    Partial --> Empty: delete, last name
    Full --> Partial: delete
```

Each box is a group of states: every book with that many names (0, 1 to `maxEntries - 1`, or `maxEntries`). Nothing leads beyond Full: `canAdd` refuses an add to a full book.

## Instances

```quint specs/BirthdayBookSmall.qnt +=
module BirthdayBookSmall {
    import BirthdayBookDesign(maxEntries = 2, names = Set("Alice", "Bob", "Charlie"), dates = Set(1, 2, 3)).* from "./BirthdayBookDesign"
}
```

```quint specs/BirthdayBookZ.qnt +=
module BirthdayBookZ {
    import BirthdayBookDesign(maxEntries = 100, names = Set("Alice", "Bob", "Charlie"), dates = Set(1, 2, 3)).* from "./BirthdayBookDesign"
}
```

| Instance | `maxEntries` | Purpose |
|---|---|---|
| `BirthdayBookSmall` | 2 | Simulation. With more names than slots, the book fills. |
| `BirthdayBookZ` | 100 | The Z's value. With 3 names it can never fill, so `bookFull` is never reached and `quint run` warns. |

Generated files: `specs/BirthdayBookSmall.qnt` and `specs/BirthdayBookZ.qnt`, one instance each. `make check SPEC=BirthdayBookDesign` runs `BirthdayBookSmall`. Add `MAIN=BirthdayBookZ` for the Z-sized instance.

## Tests

Generated file: `specs/BirthdayBookDesignTests.qnt`. Run with `make test SPEC=BirthdayBookDesign`. The tests use the values of `BirthdayBookSmall`, so two adds fill the book.

```quint specs/BirthdayBookDesignTests.qnt +=
module BirthdayBookDesignTests {

    import BirthdayBookDesign(maxEntries = 2, names = Set("Alice", "Bob", "Charlie"), dates = Set(1, 2, 3)).* from "./BirthdayBookDesign"

    <<<tests>>>

}
```

```quint "tests"
run assumptionsTest = init.expect(maxEntries >= 0 and names.size() > maxEntries)

run canAddTest = init.expect(and {
    canAdd(Map(), "Alice", 2),
    not(canAdd(Map("Alice" -> 1), "Alice", 2)),
    not(canAdd(Map("Alice" -> 1, "Bob" -> 2), "Charlie", 2)),
})

run canDeleteTest = init.expect(and {
    canDelete(Map("Alice" -> 1), "Alice"),
    not(canDelete(Map("Alice" -> 1), "Bob")),
})

run initTest = init.expect(book == Map())

run addTest = init.then(addBirthday("Alice", 1)).expect(book == Map("Alice" -> 1))

run addKnownNameFailsTest = init.then(addBirthday("Alice", 1)).then(addBirthday("Alice", 2)).fail()

run addToFullBookFailsTest =
    init.then(addBirthday("Alice", 1)).then(addBirthday("Bob", 2)).then(addBirthday("Charlie", 3)).fail()

run deleteTest =
    init.then(addBirthday("Alice", 1)).then(addBirthday("Bob", 2)).then(deleteBirthday("Bob"))
        .expect(book == Map("Alice" -> 1))

run deleteUnknownNameFailsTest = init.then(addBirthday("Alice", 1)).then(deleteBirthday("Bob")).fail()
```

| Test | Checks |
|---|---|
| `assumptionsTest` | A non-negative limit, and more names than slots. |
| `canAddTest`, `canDeleteTest` | The guards on their own, with no action run. |
| `initTest` | The book starts empty. |
| `addTest`, `deleteTest` | Each operation's effect. `deleteTest` checks the other name keeps its date. |
| `addKnownNameFailsTest`, `addToFullBookFailsTest`, `deleteUnknownNameFailsTest` | Each precondition refuses the operation when false. |

The failing deletes and adds run against a book with someone in it, so a guard that only checked "the book is not empty" would fail them.

## From the Z

| Z (`docs/newbirthdayBookCW2.tex`, lines) | Quint (this design) | Note |
|---|---|---|
| `[NAME, DATE]` (8–10) | `type NAME`, `type DATE` | Given sets. |
| `maxentries : ℕ`, `maxentries = 100` (13–17) | `const maxEntries`, with `assume maxEntriesNat` | A parameter. 100 is supplied by `BirthdayBookZ`. |
| `known : ℙ NAME` (22) | `val known` | Derived from `book`, not stored. |
| `birthday : NAME ⇸ DATE` (23) | `var book` | Stored state. |
| `known = dom birthday` (25) | none | Holds by construction, because `known` is derived from `book`. |
| `#known ≤ maxentries` (26) | `capacityInv`, and the guard in `canAdd` | Checked as an invariant and enforced by the guard. |
| `Init` (29–34) | `init` | Initial state. |
| `AddBirthday` (37–44) | `addBirthday` | Guarded by `canAdd`, including the capacity check implied by `ΔBirthdayBook`. |
| `DeleteBirthday` (47–53) | `deleteBirthday` | Guarded by `canDelete`. |
| `Invariant` schema (55–59) | none | Holds by type: a map has one value per key. |
