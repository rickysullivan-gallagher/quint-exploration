# Birthday Book Specification

## Module outline

The whole module, as a list of areas. Each `<<<area>>>` is filled in by a
section below, in whatever order reads best.

```quint specs/birthdayBook.qnt +=
module BirthdayBook {

    <<<constants>>>

    <<<types>>>

    <<<state>>>

    <<<functions>>>

    <<<invariants>>>

    <<<actions>>>

    <<<step>>>

    <<<temporal properties>>>

}
```

## Constants

Parameters of the model, fixed for a given run (`const`). maxEntries is a pure val as it 

```quint "constants"
pure val maxEntries = 100
const names: Set[NAME]
const dates: Set[DATE]
```

## Types

Type aliases and sum types for the domain (`type`).

```quint "types"
type DATE = int
type NAME = str
```

## State

The state of the birthday book module is defined in the `<<<state>>>` placeholder above.

It typically includes information such as the list of people and their birthdays.

```quint "state" +=
var known: Set[Name]
var birthday: Name -> Date
```

## Functions

Pure helpers and derived values (`pure def`, `pure val`, `def`, `val`).

```quint "functions"
// TODO: pure def ...
```

## Invariants

Properties that must hold in every reachable state (`val`, checked with `--invariant`).

```quint "invariants"
// TODO: val ...Inv = ...
```

## Actions

How the state can change: `init`, then one action per operation.

```quint "actions"
action init = all {
    maxEntries' = maxEntries,
    known' = [],
}
```

## Step

The transition relation: any one of the actions above (`action step = any { ... }`).

```quint "step"
// TODO: action step = any { ... }
```

## Temporal properties

Properties over whole behaviours (`temporal`).

```quint "temporal properties"
// TODO: temporal ...
```

## Tests

Tests live in their own module and file, `specs/birthdayBookTests.qnt`, which imports
`BirthdayBook`. `quint test` runs the definitions whose names end in `Test`
(`run ...Test`).

```quint specs/birthdayBookTests.qnt +=
module BirthdayBookTests {

    import BirthdayBook.* from "./birthdayBook"

    <<<tests>>>

}
```

```quint "tests"
// TODO: run ...Test = ...
```
