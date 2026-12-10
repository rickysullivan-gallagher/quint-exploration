# Birthday Book Specification Using Quint

A Quint translation of the Birthday Book Z specification in `docs/newbirthdayBookCW2.tex`.

This document is reference. Its sections follow the areas of the Quint module. Each one gives the Z it translates (file and line numbers), the Quint, and the correspondence between them. Where the Quint departs from the Z, a note states the difference. Discussion of why the differences exist, and what Quint shows that the Z does not, is in [`BirthdayBookGapsFixed.md`](BirthdayBookGapsFixed.md).

New to Quint? [Appendix: Z to Quint](#appendix-z-to-quint) at the end maps each Z construct and symbol used here to its Quint form.

## Module outline

Generated file: `specs/BirthdayBook.qnt`. Each `<<<area>>>` is filled in by a section below.

```quint specs/BirthdayBook.qnt +=
module BirthdayBook {

    <<<types>>>

    <<<constants>>>

    <<<state>>>

    <<<invariants>>>

    <<<observations>>>

    <<<actions>>>

    <<<steps>>>

}
```

## Types

**Z source:** `docs/newbirthdayBookCW2.tex`, lines 8–10.

```
[NAME, DATE]
```

```quint "types"
//Types
type DATE = int
type NAME = str
```

| Z | Quint | Role |
|---|---|---|
| `NAME` | `NAME` (`str`) | Given set: the names in the book. |
| `DATE` | `DATE` (`int`) | Given set: the birthdays. |

Notes:

- Z given sets are opaque. The specification only compares their elements for equality, so any Quint type with equality is a valid choice.
- The uppercase convention indicates that these are types, following the style of the original Z specification. It also makes types easy to tell apart from the lowercase constants and variables defined in the sections below, such as `names` (Constants) and `known` (State).

## Constants

**Z source:** `docs/newbirthdayBookCW2.tex`, lines 13–17 (axiomatic definition). `names` and `dates` relate to the given sets on lines 8–10, but have no Z counterpart.

```
[NAME, DATE]

maxentries : ℕ
───────────────
maxentries = 100
```

```quint "constants"
//Constants
pure val maxEntries = 100
const names: Set[NAME]
const dates: Set[DATE]
```

| Z | Quint | Kind |
|---|---|---|
| `maxentries = 100` | `maxEntries` | `pure val`, fixed at 100 |
| (none) | `names: Set[NAME]` | `const`, value supplied by an instance |
| (none) | `dates: Set[DATE]` | `const`, value supplied by an instance |

Notes:

- `maxentries` is an axiomatic definition with a value, so `maxEntries` is a `pure val`. An instance cannot change it.
- `names` and `dates` have no Z counterpart. Z's given sets list no values. These are the finite sets the simulator chooses inputs from. In Z terms, each is like a loose axiomatic definition, `names : ℙ NAME`, with no value given.
- A `const` gets its value from an instance: a module that imports `BirthdayBook` and supplies the values. This spec's instance is `BirthdayBookInstance`, defined in [Instances](#instances).

## State

**Z source:** `docs/newbirthdayBookCW2.tex`, lines 21–23 (`BirthdayBook` schema, declarations).

```
BirthdayBook
  known : ℙ NAME
  birthday : NAME ⇸ DATE
```

```quint "state" +=
//State
var known: Set[NAME]
var birthday: NAME -> DATE
```

| Z | Quint | Meaning |
|---|---|---|
| `known : ℙ NAME` | `var known: Set[NAME]` | Any subset of names. |
| `birthday : NAME ⇸ DATE` | `var birthday: NAME -> DATE` | Partial function: only added names have a date. |

The relationship between the state components:

```mermaid
erDiagram
    BIRTHDAYBOOK ||--o{ NAME : known
    NAME }o--o| DATE : birthday
```

- `known` links the book to any number of names.
- `birthday` links each name to zero or one date (`o|` at the DATE end), and each date to any number of names (`}o` at the NAME end). Zero or one is what makes `birthday` a partial function. At most one is the property stated by Z's `Invariant` schema (see [Invariants](#invariants)).

## Invariants

**Z source:** `docs/newbirthdayBookCW2.tex`, lines 24–27 (`BirthdayBook` schema, predicates) and 55–59 (`Invariant` schema).

```
known = dom birthday
#known ≤ maxentries
```

```quint "invariants"
//Invariants
invariant capacityInv = known.size() <= maxEntries
invariant birthdayInv = known == birthday.keys()
```

| Z | Quint | Meaning |
|---|---|---|
| `known = dom birthday` | `birthdayInv` | `known` is exactly the names that have a birthday. |
| `#known ≤ maxentries` | `capacityInv` | The book never holds more than `maxentries` names. |
| `Invariant` schema | none (holds by type, see notes) | No name has two dates. |

Notes:

- In Z, the predicates are part of the state schema, so every state satisfies them by definition. In Quint they are invariants: checked by simulation (`make check SPEC=BirthdayBook`), not enforced.
- Each is declared with the `invariant` keyword, so `quint run` checks all of them without being told which, and names any that is violated.
- The `Invariant` schema, `∀ b0, b1 : birthday • first b0 = first b1 ⇒ second b0 = second b1`, states that no name maps to two dates. A Quint map holds one value per key, so the property holds by type and has no `val`. It is also implied in Z by the declaration `birthday : NAME ⇸ DATE`.

## Observations

**Z source:** none directly. In Z, precondition calculation works out `pre Op`, the condition under which an operation can apply. The Z birthday book does not calculate any. For a worked example on a different specification, see the Security System of COMPX554 Coursework 3 Part A (`docs/cw3a.tex`, lines 542–576). If `pre Op` were false, the operation could never be applied. These observations are the runnable counterpart: they check that some state the simulator reaches satisfies each precondition.

```quint "observations"
//Observations
observation addPossible = known.size() < maxEntries and names.exclude(known) != Set()
observation deletePossible = known != Set()
```

| Z | Quint | Meaning |
|---|---|---|
| `pre AddBirthday` is not false | `addPossible` | Some state has room and a name not yet in the book. |
| `pre DeleteBirthday` is not false | `deletePossible` | Some state has a name in the book. |

Notes:

- An observation must be true in **at least one** state the simulator visits. An invariant must be true in **every** state.
- `quint run` counts each `observation` automatically and shows the percentage of runs that reached it. If an observation is never reached, Quint prints a warning instead of `[ok]`.
- `addPossible` holds in the initial state. `deletePossible` only becomes true after a name is added, so reaching it also shows that `addBirthday` can fire.

## Actions

Each Z operation schema is one action. Inside `all { }`, a plain `bool` is a guard (the action cannot happen when it is false), and `x' = ...` is an update (the value of `x` in the next state).

### init

**Z source:** `docs/newbirthdayBookCW2.tex`, lines 29–34 (`Init`).

```
known = ∅
birthday = ∅
```

```quint "actions"
//Actions
action init = all {
    known' = Set(),
    birthday' = Map(),
}
```

| Z | Quint | Meaning |
|---|---|---|
| `known = ∅` | `known' = Set()` | No names are known. |
| `birthday = ∅` | `birthday' = Map()` | No birthdays are recorded. |

Notes:

- Z's `Init` constrains the state with unprimed names. Quint's `init` assigns the first state, so it uses primed names. Both describe the same empty book.

### addBirthday

**Z source:** `docs/newbirthdayBookCW2.tex`, lines 37–44 (`AddBirthday`).

```
ΔBirthdayBook
name? : NAME
date? : DATE
───────────────
name? ∉ known
birthday' = birthday ∪ {name? ↦ date?}
```

```quint "actions" +=

action addBirthday(name: NAME, date: DATE): bool = all {
    not(known.contains(name)),
    known.size() < maxEntries,
    known' = known.union(Set(name)),
    birthday' = birthday.put(name, date),
}
```

| Z | Quint | Role |
|---|---|---|
| `name? : NAME`, `date? : DATE` | parameters `name`, `date` | inputs |
| `name? ∉ known` | `not(known.contains(name))` | guard |
| (implied by `ΔBirthdayBook`) | `known.size() < maxEntries` | guard |
| `birthday' = birthday ∪ {name? ↦ date?}` | `birthday' = birthday.put(name, date)` | update |
| (implied by `known = dom birthday`) | `known' = known.union(Set(name))` | update |

Notes:

- `known'` is not stated in the Z. It follows from the predicate `known = dom birthday` applied to the after-state. Quint requires every `var` to be assigned, so it is written out.
- The capacity guard has no line in `AddBirthday`. It comes from `ΔBirthdayBook`, which requires the after-state to satisfy the `BirthdayBook` predicate `#known' ≤ maxentries`. Adding a name increases `#known` by one, so the operation can only apply when `#known < maxentries`. Z leaves this precondition implicit. Quint has no implicit preconditions, so it is written as a guard. What happens if it is left out is shown in [Gap 1 of `BirthdayBookGapsFixed.md`](BirthdayBookGapsFixed.md#gap-1-the-hidden-capacity-precondition).
- `put` adds a new key. `set` only updates an existing key and fails on a new one.

### deleteBirthday

**Z source:** `docs/newbirthdayBookCW2.tex`, lines 47–53 (`DeleteBirthday`).

```
ΔBirthdayBook
name? : NAME
───────────────
name? ∈ known
birthday \ {name? ↦ birthday(name?)} = birthday'
```

```quint "actions" +=

action deleteBirthday(name: NAME): bool = all {
    known.contains(name),
    known' = known.exclude(Set(name)),
    birthday' = birthday.keys().exclude(Set(name)).mapBy(key => birthday.get(key)),
}
```

| Z | Quint | Role |
|---|---|---|
| `name? : NAME` | parameter `name` | input |
| `name? ∈ known` | `known.contains(name)` | guard |
| `birthday \ {name? ↦ birthday(name?)} = birthday'` | `birthday' = birthday.keys().exclude(Set(name)).mapBy(...)` | update |
| (implied by `known = dom birthday`) | `known' = known.exclude(Set(name))` | update |

Notes:

- Quint has no operator that removes a key from a map. The update builds a new map from every key except `name`.

### Requirements traceability

Which Quint definitions relate to each `BirthdayBook` predicate:

```mermaid
requirementDiagram
    requirement knownIsDom {
        id: BB1
        text: "known = dom birthday"
    }
    requirement capacity {
        id: BB2
        text: "#known ≤ maxentries"
    }
    element birthdayInv {
        type: "invariant"
    }
    element capacityInv {
        type: "invariant"
    }
    element addBirthday {
        type: "action"
    }
    element deleteBirthday {
        type: "action"
    }
    birthdayInv - verifies -> knownIsDom
    capacityInv - verifies -> capacity
    addBirthday - satisfies -> knownIsDom
    addBirthday - satisfies -> capacity
    deleteBirthday - satisfies -> knownIsDom
```

- `verifies`: the invariant checks the predicate in every state the simulator visits.
- `satisfies`: the action keeps the predicate true by how it updates the state.
- `addBirthday` satisfies `capacity` through its capacity guard. `deleteBirthday` only makes the book smaller, so it cannot break `capacity`.

## Steps

**Z source:** none. A run of the model is `init` followed by repeated steps. `step` defines what a single step can do.

```quint "steps"
//Steps
action step = {
    nondet name = names.oneOf()
    nondet date = dates.oneOf()

    any {
        addBirthday(name, date),
        deleteBirthday(name),
    }
}
```

Each step picks any name from `names` and any date from `dates` (`nondet`), then tries one of the two actions (`any`). `addBirthday` can only happen if the name is not in the book and the book is not full. `deleteBirthday` can only happen if the name is in the book. If the chosen action can't happen, the simulator makes a different choice.

What one step does:

```mermaid
flowchart LR
    S([step]) --> N[Pick any name and any date]
    N --> C{Try one action}
    C -->|add| G1{Is the name in the book?}
    G1 -->|no| F{Is the book full?}
    F -->|no| U1[Add the name with that date]
    F -->|yes| X[Action can't happen]
    G1 -->|yes| X
    C -->|delete| G2{Is the name in the book?}
    G2 -->|yes| U2[Remove the name and its date]
    G2 -->|no| X
```


## Instances

**Z source:** none. `BirthdayBook` cannot run without values for its `const`s. Generated file: `specs/BirthdayBookInstance.qnt`.

```quint specs/BirthdayBookInstance.qnt +=
module BirthdayBookInstance {
    import BirthdayBook(names = Set("Alice", "Bob", "Charlie"), dates = Set(1, 2, 3)).* from "./BirthdayBook"
}
```

| `const` | Value |
|---|---|
| `names` | `Set("Alice", "Bob", "Charlie")` |
| `dates` | `Set(1, 2, 3)` |

- `maxEntries` is a `pure val` and is not supplied.
- Checked by `make check SPEC=BirthdayBook` (file `specs/BirthdayBookInstance.qnt`, every declared invariant).
- With 3 names and `maxEntries` = 100, this instance can never fill the book. The capacity guard in `addBirthday` is always true here, and `capacityInv` cannot fail. The capacity limit is exercised by [Tests](#tests) instead.

## Tests

**Z source:** none directly. Each test checks one claim the Z makes: an operation's effect, or that its precondition refuses the operation when false.

Generated file: `specs/BirthdayBookTests.qnt`. Run with `make test SPEC=BirthdayBook`. `quint test` runs the definitions whose names end in `Test`.

The tests module supplies `names` and `dates` the same way `BirthdayBookInstance` does.

```quint specs/BirthdayBookTests.qnt +=
module BirthdayBookTests {

    import BirthdayBook(names = Set("Alice", "Bob", "Charlie"), dates = Set(1, 2, 3)).* from "./BirthdayBook"

    <<<tests>>>

}
```

```quint "tests"

run initIsEmptyTest = {
    init
        .expect(and {
            known == Set(),
            birthday == Map(),
        })
}
        
run addKnownNameFailsTest = {
    init
        .then(addBirthday("Alice", 1))
        .then(addBirthday("Alice", 2))
        .fail()
}
    
run deleteUnknownNameFailsTest =  {
    init
        .then(addBirthday("Alice", 1))
        .then(deleteBirthday("Bob"))
        .fail()
}

run addRecordsBirthdayTest = {
    init
        .then(addBirthday("Alice", 1))
        .expect(and {
            known == Set("Alice"),
            birthday == Map("Alice" -> 1),
        })
}

run deleteRecordsBirthdayTest = {
    init
        .then(addBirthday("Alice", 1))
        .then(addBirthday("Bob", 2))
        .expect(and {
            known == Set("Alice", "Bob"),
            birthday == Map("Alice" -> 1, "Bob" -> 2),
        })
        .then(deleteBirthday("Bob"))
        .expect(and {
            known == Set("Alice"),
            birthday == Map("Alice" -> 1),
        })
}

// Quint cannot turn the reps index i into a string, so names come from a fixed list.
// maxEntries + 1 distinct names: enough to fill the book and try one more.
pure val testNames: List[NAME] = [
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

run testNamesLengthTest = {
    init
        .expect(testNames.length() == maxEntries + 1)
}

run fillToCapacityTest = {
    init
        .then(maxEntries.reps(i => addBirthday(testNames[i], 1)))
        .expect(and {
            known.size() == maxEntries,
            capacityInv and birthdayInv,
        })
}

run addToFullBookFailsTest = {
    init
        .then(maxEntries.reps(i => addBirthday(testNames[i], 1)))
        .then(addBirthday(testNames[maxEntries], 1))
        .fail()
}
```

| Test | Z checked | Kind |
|---|---|---|
| `initIsEmptyTest` | `Init`: `known = ∅`, `birthday = ∅` | effect |
| `addRecordsBirthdayTest` | `AddBirthday`: `birthday' = birthday ∪ {name? ↦ date?}` | effect |
| `addKnownNameFailsTest` | `AddBirthday` precondition `name? ∉ known` | refused |
| `deleteRecordsBirthdayTest` | `DeleteBirthday`: removes `name?` and nothing else | effect |
| `deleteUnknownNameFailsTest` | `DeleteBirthday` precondition `name? ∈ known` | refused |
| `testNamesLengthTest` | (setup) `testNames` has `maxEntries + 1` names | setup |
| `fillToCapacityTest` | `#known ≤ maxentries`: the book accepts exactly `maxEntries` names, and both invariants hold when full | effect |
| `addToFullBookFailsTest` | `AddBirthday` capacity precondition, implied by `ΔBirthdayBook` | refused |

Notes:

- A **refused** test ends with `.fail()`: it passes only if the last action cannot happen, because one of its guards is false.
- An **effect** test ends with `.expect(...)`: it passes only if the condition holds in the state after the last action. `.expect(and { … })` checks several conditions at once. If the condition is false, the test fails with `Expect condition does not hold true`.
- `deleteUnknownNameFailsTest` adds a different name first, so the book is not empty. A wrong guard such as "the book is not empty" would let the delete happen, and the test would fail.
- `deleteRecordsBirthdayTest` deletes one of two names and checks the other remains with its date. This would catch a delete that removed more than the given name.
- `fillToCapacityTest` and `addToFullBookFailsTest` exercise the capacity guard. `maxEntries.reps(i => ...)` runs `addBirthday` `maxEntries` times, with `i` counting from 0.
- Each add needs a new name, but Quint strings are opaque: there is no way to turn `i` into a string. `testNames` is a fixed list of `maxEntries + 1` names, and `testNames[i]` picks the name for step `i`. If `maxEntries` grows, the list must grow with it.
- `addBirthday` does not check that a name is in `names`, so the test names need not be in the instance's `names`.
- `testNamesLengthTest` fails with a clear message if the list is too short, rather than an out-of-bounds error in the capacity tests.
- The capacity tests are the only checks that reach a full book. `BirthdayBookInstance` has 3 names, so simulation never gets near `maxEntries` (see [Instances](#instances)).

## Appendix: Z to Quint

For readers who know Z but not Quint: the Z constructs and symbols this spec uses, and the Quint that replaces them. Each section above gives the mapping for its own lines; this appendix collects it in one place.

### Constructs

| Z | Quint | Notes |
|---|---|---|
| Specification document | `module` | A module groups every definition. Z has no module system. |
| Given set `[X]` | `type X = ...` | A Quint type must be concrete (`str`, `int`, ...). |
| Axiomatic definition with a value, `c : T` / `c = v` | `pure val c = v` | Fixed. Cannot be changed from outside. |
| Axiomatic definition with no value (loose), `c : T` | `const c: T` | Value supplied later by an instance module. |
| State schema, declaration part | `var` | One `var` per state component. |
| State schema, predicate part | `invariant` | Checked by simulation, not enforced. See below. |
| Initial state schema | `action init` | Assigns the first state. |
| Operation schema | `action` | One action per operation. |
| Input `x?` | Action parameter `x` | |
| Precondition predicate | Guard: a `bool` line inside `all { }` | When false, the action cannot happen. |
| After-state `x'` | `x' = ...` | Same meaning as in Z: the value of `x` in the next state. |
| Predicate lines of a schema (implicitly conjoined) | `all { ... }` | Every line must hold. |
| Schema disjunction, `Op1 ∨ Op2` | `any { ... }` | Exactly one of the actions happens. |
| (none) | `nondet x = S.oneOf()` | Chooses any value from `S`. Used to supply inputs. |

### Notation

| Z | Quint | Meaning |
|---|---|---|
| `ℙ X` | `Set[X]` | Sets of `X`. |
| `X ⇸ Y` | `X -> Y` | Partial function from `X` to `Y`. In Quint, a map. |
| `∅` | `Set()` for a set, `Map()` for a map | Empty set or empty function. |
| `x ∈ S`, `x ∉ S` | `S.contains(x)`, `not(S.contains(x))` | Membership and non-membership. |
| `S ∪ T`, `S \ T` (on sets) | `S.union(T)`, `S.exclude(T)` | Union and difference. |
| `#S` | `S.size()` | Number of elements. |
| `dom f` | `f.keys()` | Domain: the inputs `f` is defined for. |
| `f(x)` | `f.get(x)` | Value of `f` at `x`. |
| `f ∪ {x ↦ y}` (new `x`) | `f.put(x, y)` | Adds an entry for a new `x`. |
| `=` | `==` | Equality. |
| `≤` | `<=` | Less than or equal. |
| `∧`, `∨`, `¬` | `and`, `or`, `not` | Conjunction, disjunction, negation. |

### Differences in meaning

- **Functions are not sets of pairs.** In Z, `birthday` is a set of `name ↦ date` pairs, so set operators like `∪` and `\` apply to it. A Quint map is not a set. Map updates use map operations (`put`, `keys`, `mapBy`) instead.
- **No `Δ`.** Quint has no schema inclusion. Every action must assign every `var`, and a `var` that does not change is written `x' = x`.
- **No implicit preconditions.** In Z, an operation's precondition includes whatever the state schema requires of the after-state. In Quint, an action's only preconditions are the guards written in it.
- **State predicates are checked, not enforced.** In Z, every state satisfies the state schema by definition. In Quint, an invariant is a `val` that the simulator evaluates in each state it visits, flagging any state where it is false.
- **Given sets are finite in a run.** Z given sets are unspecified and may be infinite. To run the model, Quint needs a finite set of values to choose from: `names` and `dates` (see [Constants](#constants)).
