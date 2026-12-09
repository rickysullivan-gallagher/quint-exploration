# Literate Quint: specs/*.md are the source of truth; specs/*.qnt are generated.
#
# Tangling uses lmt (https://github.com/driusan/lmt), as in
# https://quint.sh/docs/literate. lmt resolves the file names in code fences
# (e.g. ```quint specs/door.qnt) relative to the current directory, so these
# rules must run from the repo root.
#
# A spec specs/<name>.md writes specs/<name>.qnt (the model). If it also has a
# fence for specs/<name>Tests.qnt, that file holds its tests module.
#
# Usage:
#   make                      tangle every spec
#   make typecheck            tangle + typecheck every spec
#   make test SPEC=door       tangle + run one spec's tests (specs/doorTests.qnt)
#   make run SPEC=door MAIN=Door
#   make check SPEC=birthdayBook   (MAIN/INIT/STEP/MAX_STEPS default per spec; INV=... checks only the named invariants)
#   make watch                re-tangle whenever a spec .md changes (Ctrl-C to stop)
#   make watch WATCH_TARGETS="tangle typecheck"

LMT     ?= lmt
QUINT   ?= quint
FSWATCH ?= fswatch

SPEC_DIR := specs

# One spec by name (SPEC=door), or all of them by default.
ifdef SPEC
SPECS := $(SPEC_DIR)/$(SPEC).md
else
SPECS := $(wildcard $(SPEC_DIR)/*.md)
endif
# Model files, only for specs whose .md has a fence naming specs/<name>.qnt.
QNTS := $(foreach m,$(SPECS),$(if $(shell grep -lF '$(m:.md=.qnt)' $(m)),$(m:.md=.qnt)))
# Tests files, only for specs whose .md has a fence naming specs/<name>Tests.qnt.
TEST_QNTS := $(foreach m,$(SPECS),$(if $(shell grep -lF '$(m:.md=Tests.qnt)' $(m)),$(m:.md=Tests.qnt)))
ALL_QNTS  := $(QNTS) $(TEST_QNTS)

# Optional: module to run/test. If unset, quint computes it from the file name.
MAIN ?=
MAIN_FLAG := $(if $(MAIN),--main $(MAIN))

# Optional for `make check`: check only these invariants (one name, or several in quotes)
# instead of every `invariant` the spec declares.
INV ?=

# Per-spec defaults for `make check`, so `make check SPEC=<name>` is enough.
# MAIN=, INIT= and STEP= on the command line still override them.
CHECK_MAIN_birthdayBook := BirthdayBookInstance
CHECK_MAIN_birthdayBookGapsFixed := BirthdayBookLiteral
CHECK_MAIN_birthdayBookDesign := BirthdayBookSmall
CHECK_STEP_birthdayBookGapsFixed := stepLiteral
# Long enough that a trace could fill the book (maxEntries = 100) and overfill it.
CHECK_MAX_STEPS_birthdayBookGapsFixed := 300

CHECK_MAIN = $(or $(MAIN),$(CHECK_MAIN_$(SPEC)))
CHECK_INIT = $(or $(INIT),$(CHECK_INIT_$(SPEC)))
CHECK_STEP = $(or $(STEP),$(CHECK_STEP_$(SPEC)))
CHECK_MAX_STEPS = $(or $(MAX_STEPS),$(CHECK_MAX_STEPS_$(SPEC)))
CHECK_MAX_SAMPLES = $(or $(MAX_SAMPLES),$(CHECK_MAX_SAMPLES_$(SPEC)))
INV_FLAG   = $(if $(INV),--invariants $(INV))
INIT_FLAG  = $(if $(CHECK_INIT),--init $(CHECK_INIT))
STEP_FLAG  = $(if $(CHECK_STEP),--step $(CHECK_STEP))
MAX_STEPS_FLAG = $(if $(CHECK_MAX_STEPS),--max-steps $(CHECK_MAX_STEPS))
MAX_SAMPLES_FLAG = $(if $(CHECK_MAX_SAMPLES),--max-samples $(CHECK_MAX_SAMPLES))

# Specs whose tests live inside their own modules, not in a <name>Tests.qnt file.
# `make test` runs `quint test --main <module>` on the spec's .qnt for each one.
TEST_MAINS_birthdayBookGapsFixed := BirthdayBookLiteral
IN_MODULE_TESTS := $(foreach m,$(SPECS),$(if $(TEST_MAINS_$(basename $(notdir $(m)))),$(m:.md=.qnt)))

# Targets `make watch` re-runs on each change.
WATCH_TARGETS ?= tangle

.PHONY: all tangle parse typecheck test run check watch clean help

all: tangle

## tangle: extract .qnt files from the literate .md specs
tangle: $(ALL_QNTS)

# One lmt run writes every file a spec names. The Tests rule comes first so
# doorTests.qnt is built from door.md, not from a (nonexistent) doorTests.md.
$(SPEC_DIR)/%Tests.qnt: $(SPEC_DIR)/%.md
	$(LMT) $<

$(SPEC_DIR)/%.qnt: $(SPEC_DIR)/%.md
	$(LMT) $<

## parse: parse and resolve names
parse: $(ALL_QNTS)
	@for f in $^; do echo "== parse $$f"; $(QUINT) parse $$f || exit 1; done

## typecheck: infer and check types
typecheck: $(ALL_QNTS)
	@for f in $^; do echo "== typecheck $$f"; $(QUINT) typecheck $$f || exit 1; done

## test: run each spec's tests (a <name>Tests.qnt module, or the modules in TEST_MAINS_<name>)
test: $(TEST_QNTS) $(IN_MODULE_TESTS)
	@$(if $(TEST_QNTS)$(IN_MODULE_TESTS),true,echo "== no tests for: $(SPECS)")
	@for f in $(TEST_QNTS); do echo "== test $$f"; $(QUINT) test $(MAIN_FLAG) $$f || exit 1; done
	@$(foreach f,$(IN_MODULE_TESTS),$(foreach main,$(TEST_MAINS_$(basename $(notdir $(f)))),echo "== test $(f) --main $(main)"; $(QUINT) test --main $(main) $(f) || exit 1;))

## run: random simulation of each model (uses the module's init and step)
run: $(QNTS)
	@for f in $^; do echo "== run $$f"; $(QUINT) run $(MAIN_FLAG) $$f || exit 1; done

## check: random simulation checking the spec's invariants (SPEC=...; MAIN defaults per spec; INV=... to narrow)
check: $(QNTS)
	@test -n "$(SPEC)" || { echo "SPEC not set: name the spec to check. Example: make check SPEC=birthdayBook"; exit 1; }
	@test -n "$(CHECK_MAIN)" || { echo "No instance module for $(SPEC): pass MAIN=<module> or add CHECK_MAIN_$(SPEC) to the Makefile"; exit 1; }
	@echo "== check $(QNTS): main=$(CHECK_MAIN)$(if $(CHECK_INIT), init=$(CHECK_INIT))$(if $(CHECK_STEP), step=$(CHECK_STEP))$(if $(CHECK_MAX_STEPS), max-steps=$(CHECK_MAX_STEPS)) invariants=$(or $(INV),all declared)"
	@$(QUINT) run $(QNTS) --main $(CHECK_MAIN) $(INIT_FLAG) $(STEP_FLAG) $(MAX_STEPS_FLAG) $(MAX_SAMPLES_FLAG) $(INV_FLAG)

## watch: re-run WATCH_TARGETS (default: tangle) when a specs/*.md changes
# Only .md files trigger a rebuild, so writing the .qnt files can't loop.
# A failed build is reported and the watch carries on.
watch:
	@command -v $(FSWATCH) >/dev/null || { echo "fswatch not found: brew install fswatch"; exit 1; }
	@$(MAKE) --no-print-directory $(WATCH_TARGETS) || true
	@echo "== watching $(SPEC_DIR)/*.md (Ctrl-C to stop)"
	@$(FSWATCH) -o -E -e '.*' -i '\.md$$' $(SPEC_DIR) | while read -r _; do \
		echo "== change detected, running: $(WATCH_TARGETS)"; \
		$(MAKE) --no-print-directory $(WATCH_TARGETS) || true; \
	done

## clean: delete generated .qnt files
clean:
	rm -f $(ALL_QNTS)

## help: list targets
help:
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/^## /  /'
