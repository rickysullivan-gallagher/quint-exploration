# Door Specification

## Module outline

The whole module, as a list of areas. Each `<<<area>>>` is filled in by a
section below, in whatever order reads best.

```quint specs/door.qnt +=
module Door {

    <<<imports>>>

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

## Imports

Other modules this spec builds on.

```quint "imports"
// TODO: import ... from "..."
```

## Constants

Parameters of the model, fixed for a given run (`const`).

```quint "constants"
// TODO: const ...
```

## Types

Type aliases and sum types for the domain (`type`).

```quint "types"
// TODO: type ...
```

## State

The state of the door module is defined in the `<<<state>>>` placeholder above.

It typically includes information such as whether the door is open or closed, and whether it is locked or unlocked.

```quint "state" +=
var isOpen: bool
var isLocked: bool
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
// TODO: action init = all { ... }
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

Tests live in their own module and file, `specs/doorTests.qnt`, which imports
`Door`. `quint test` runs the definitions whose names end in `Test`
(`run ...Test`).

```quint specs/doorTests.qnt +=
module DoorTests {

    import Door.* from "./door"

    <<<tests>>>

}
```

```quint "tests"
// TODO: run ...Test = ...
```
