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
QNTS := $(SPECS:.md=.qnt)
# Tests files, only for specs whose .md has a fence naming specs/<name>Tests.qnt.
TEST_QNTS := $(foreach m,$(SPECS),$(if $(shell grep -lF '$(m:.md=Tests.qnt)' $(m)),$(m:.md=Tests.qnt)))
ALL_QNTS  := $(QNTS) $(TEST_QNTS)

# Optional: module to run/test. If unset, quint computes it from the file name.
MAIN ?=
MAIN_FLAG := $(if $(MAIN),--main $(MAIN))

# Targets `make watch` re-runs on each change.
WATCH_TARGETS ?= tangle

.PHONY: all tangle parse typecheck test run watch clean help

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

## test: run each spec's tests module (definitions ending in "Test")
test: $(TEST_QNTS)
	@$(if $(TEST_QNTS),true,echo "== no *Tests.qnt for: $(SPECS)")
	@for f in $^; do echo "== test $$f"; $(QUINT) test $(MAIN_FLAG) $$f || exit 1; done

## run: random simulation of each model (uses the module's init and step)
run: $(QNTS)
	@for f in $^; do echo "== run $$f"; $(QUINT) run $(MAIN_FLAG) $$f || exit 1; done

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
