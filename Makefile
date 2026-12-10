# Literate Quint: specs/*.md are the source of truth; specs/*.qnt are generated.
#
# Tangling uses lmt (https://github.com/driusan/lmt), as in
# https://quint.sh/docs/literate. lmt resolves the file names in code fences
# (e.g. ```quint specs/Door.qnt) relative to the current directory, so these
# rules must run from the repo root.
#
# Layout: each generated .qnt holds exactly one module and is named after it
# (module BirthdayBookInstance -> specs/BirthdayBookInstance.qnt). quint's
# default main module is the file's base name, so no command needs --main.
# A spec specs/<Name>.md, named after its main module, writes every file its
# fences name: the model, its instances, and its <Name>Tests.qnt.
#
# Usage:
#   make                      tangle every spec
#   make typecheck            tangle + typecheck every spec
#   make test SPEC=Door       tangle + run one spec's tests
#   make run SPEC=Door        random simulation of the spec's default instance
#   make check SPEC=BirthdayBook   (MAIN=<instance>, INIT/STEP/MAX_STEPS default per spec; INV=... checks only the named invariants)
#   make watch                re-tangle whenever a spec .md changes (Ctrl-C to stop)
#   make watch WATCH_TARGETS="tangle typecheck"

LMT     ?= lmt
QUINT   ?= quint
FSWATCH ?= fswatch

SPEC_DIR := specs

# One spec by name (SPEC=Door), or all of them by default.
ifdef SPEC
SPECS := $(SPEC_DIR)/$(SPEC).md
else
SPECS := $(wildcard $(SPEC_DIR)/*.md)
endif

# The .qnt files a spec writes: the paths in its ```quint specs/<X>.qnt fences.
outs_of   = $(shell sed -n 's|^```quint \($(SPEC_DIR)/[A-Za-z0-9_]*\.qnt\).*|\1|p' $(1) | sort -u)
name_of   = $(basename $(notdir $(1)))
ALL_QNTS := $(foreach m,$(SPECS),$(call outs_of,$(m)))

# Optional: the instance module (and so the file) to run or check, in place of
# the spec's default INSTANCE_<Name>. Example: make check SPEC=BirthdayBookDesign MAIN=BirthdayBookZ
MAIN ?=

# Optional for `make check`: check only these invariants (one name, or several in quotes)
# instead of every `invariant` the spec declares.
INV ?=

# Per-spec defaults, so `make run|check SPEC=<Name>` is enough.
# INSTANCE_<Name> is the module that gives the spec's consts their values: the
# only kind of module that can be simulated. MAIN=, INIT= and STEP= on the
# command line still override these.
INSTANCE_BirthdayBook := BirthdayBookInstance
INSTANCE_BirthdayBookGapsFixed := BirthdayBookLiteral
INSTANCE_BirthdayBookDesign := BirthdayBookSmall
CHECK_STEP_BirthdayBookGapsFixed := stepLiteral
# Long enough that a trace could fill the book (maxEntries = 100) and overfill it.
CHECK_MAX_STEPS_BirthdayBookGapsFixed := 300

instance_of = $(or $(MAIN),$(INSTANCE_$(call name_of,$(1))))
RUN_QNTS := $(sort $(foreach m,$(SPECS),$(if $(call instance_of,$(m)),$(SPEC_DIR)/$(call instance_of,$(m)).qnt)))

CHECK_QNT = $(if $(call instance_of,$(SPEC)),$(SPEC_DIR)/$(call instance_of,$(SPEC)).qnt)
CHECK_INIT = $(or $(INIT),$(CHECK_INIT_$(SPEC)))
CHECK_STEP = $(or $(STEP),$(CHECK_STEP_$(SPEC)))
CHECK_MAX_STEPS = $(or $(MAX_STEPS),$(CHECK_MAX_STEPS_$(SPEC)))
CHECK_MAX_SAMPLES = $(or $(MAX_SAMPLES),$(CHECK_MAX_SAMPLES_$(SPEC)))
INV_FLAG   = $(if $(INV),--invariants $(INV))
INIT_FLAG  = $(if $(CHECK_INIT),--init $(CHECK_INIT))
STEP_FLAG  = $(if $(CHECK_STEP),--step $(CHECK_STEP))
MAX_STEPS_FLAG = $(if $(CHECK_MAX_STEPS),--max-steps $(CHECK_MAX_STEPS))
MAX_SAMPLES_FLAG = $(if $(CHECK_MAX_SAMPLES),--max-samples $(CHECK_MAX_SAMPLES))

# Tests: every generated *Tests.qnt, plus, for specs whose tests sit inside
# another module, the files named in TEST_FILES_<Name>.
TEST_FILES_BirthdayBookGapsFixed := BirthdayBookLiteral
TEST_QNTS := $(filter %Tests.qnt,$(ALL_QNTS)) \
             $(foreach m,$(SPECS),$(patsubst %,$(SPEC_DIR)/%.qnt,$(TEST_FILES_$(call name_of,$(m)))))

# Targets `make watch` re-runs on each change.
WATCH_TARGETS ?= tangle

.PHONY: all tangle parse typecheck test run check watch clean help

all: tangle

## tangle: extract .qnt files from the literate .md specs
tangle: $(ALL_QNTS)

# One rule per spec: every file its fences name depends on the spec, and one
# lmt run writes them all. (GNU Make 3.81 on macOS has no grouped targets, so
# lmt may run once per file; it's idempotent.)
$(foreach m,$(SPECS),$(eval $(call outs_of,$(m)): $(m) ; $$(LMT) $$<))

## parse: parse and resolve names
parse: $(ALL_QNTS)
	@for f in $^; do echo "== parse $$f"; $(QUINT) parse $$f || exit 1; done

## typecheck: infer and check types
typecheck: $(ALL_QNTS)
	@for f in $^; do echo "== typecheck $$f"; $(QUINT) typecheck $$f || exit 1; done

## test: run each spec's tests (its <Name>Tests.qnt, or the files in TEST_FILES_<Name>)
test: $(ALL_QNTS)
	@$(if $(strip $(TEST_QNTS)),true,echo "== no tests for: $(SPECS)")
	@for f in $(TEST_QNTS); do echo "== test $$f"; $(QUINT) test $$f || exit 1; done

## run: random simulation of each spec's instance (uses the module's init and step)
run: $(ALL_QNTS)
	@for f in $(RUN_QNTS); do echo "== run $$f"; $(QUINT) run $$f || exit 1; done

## check: random simulation checking the spec's invariants (SPEC=...; MAIN=<instance> defaults per spec; INV=... to narrow)
check: $(ALL_QNTS)
	@test -n "$(SPEC)" || { echo "SPEC not set: name the spec to check. Example: make check SPEC=BirthdayBook"; exit 1; }
	@test -n "$(CHECK_QNT)" || { echo "No instance for $(SPEC): pass MAIN=<instance module> or add INSTANCE_$(SPEC) to the Makefile"; exit 1; }
	@test -f "$(CHECK_QNT)" || { echo "$(CHECK_QNT) not found: no fence in $(SPECS) writes it"; exit 1; }
	@echo "== check $(CHECK_QNT)$(if $(CHECK_INIT), init=$(CHECK_INIT))$(if $(CHECK_STEP), step=$(CHECK_STEP))$(if $(CHECK_MAX_STEPS), max-steps=$(CHECK_MAX_STEPS)) invariants=$(or $(INV),all declared)"
	@$(QUINT) run $(CHECK_QNT) $(INIT_FLAG) $(STEP_FLAG) $(MAX_STEPS_FLAG) $(MAX_SAMPLES_FLAG) $(INV_FLAG)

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
