# nodb — pure-Nolang SQLite-compatible engine
#
# The engine is a Nolang package; the compiler is an external tool. CI and
# local builds both pin the same compiler release so the gate is reproducible.

NO_VERSION := v0.4.63
NO_RELEASE := https://github.com/lizongying/nolang/releases/download/$(NO_VERSION)
NO_BIN     := $(abspath bin/no)
SQLITE     := /usr/bin/sqlite3
# Use an existing bin/no if present, otherwise fall back to PATH.
NO         ?= $(if $(wildcard $(NO_BIN)),$(NO_BIN),no)

# --- Agent skill/rule sync (from the nolang repo) ---
NO_LANG_REPO    := https://github.com/lizongying/nolang.git
NO_LANG_BRANCH  := main
SKILLS_DIR      := .agents/skills
SKILLS_REMOTE   := .agents/skills
RULES_DIR       := .agents/rules
RULES_REMOTE    := .agents/rules

.PHONY: all test-nosql test vet fixture-check bootstrap-no check-no-version sync-agents help

all: test-nosql

# Fail fast instead of running the gate with a stale bin/no on PATH.
check-no-version:
	@version="$$($(NO) version 2>/dev/null)"; \
	case "$$version" in \
		*$(NO_VERSION)*) ;; \
		*) echo "expected no $(NO_VERSION), got: $$version (run 'make bootstrap-no')" >&2; exit 1 ;; \
	esac

# Full package gate: build --check (lib + CLI entry), vet, all strict tests, canonical fixtures.
test-nosql: check-no-version
	$(MAKE) -C nodb test-nosql NO=$(NO) SQLITE=$(abspath $(SQLITE))

test: test-nosql

vet: check-no-version
	cd nodb && $(NO) vet .

fixture-check:
	$(MAKE) -C nodb fixture-check SQLITE=$(abspath $(SQLITE))

# Download the pinned compiler (with bundled LLVM) for local development.
# Platform is auto-detected from `uname`; override NO_PLATFORM to force one.
NO_PLATFORM ?= $(shell uname -s | tr '[:upper:]' '[:lower:]')-$(shell uname -m | sed 's/arm64/arm64/;s/x86_64/amd64/')
bootstrap-no:
	mkdir -p bin
	curl -fsSL "$(NO_RELEASE)/no-llvm-$(NO_PLATFORM)-$(NO_VERSION)" -o $(NO_BIN)
	chmod +x $(NO_BIN)
	$(NO_BIN) version

# Sync .agents/skills and .agents/rules from the nolang repo.
# Remote files overwrite same-named local files; local-only files are kept.
# The scratch clone lives under the project tmp/ dir and is removed on exit.
.PHONY: sync-agents
sync-agents:
	@echo "==> Fetching skills & rules from $(NO_LANG_REPO) ($(NO_LANG_BRANCH))..."
	@mkdir -p tmp
	@tmp=$$(mktemp -d "$(CURDIR)/tmp/sync-agents-XXXXXX"); \
	trap 'rm -rf "$$tmp"' EXIT; \
	git clone -q --depth 1 --filter=blob:none --sparse -b $(NO_LANG_BRANCH) $(NO_LANG_REPO) "$$tmp/repo" && \
	git -C "$$tmp/repo" sparse-checkout set $(SKILLS_REMOTE) $(RULES_REMOTE) && \
	echo "==> Syncing to $(SKILLS_DIR)/ and $(RULES_DIR)/..." && \
	for spec in "$(SKILLS_REMOTE)@$(CURDIR)/$(SKILLS_DIR)" "$(RULES_REMOTE)@$(CURDIR)/$(RULES_DIR)"; do \
		src="$${spec%%@*}"; dest_root="$${spec#*@}"; \
		mkdir -p "$$dest_root"; \
		(cd "$$tmp/repo" && find "$$src" -type f) | while read f; do \
			dest="$$dest_root/$${f#$$src/}"; \
			mkdir -p "$$(dirname "$$dest")"; \
			cp "$$tmp/repo/$$f" "$$dest"; \
		done; \
	done
	@echo "==> Done. Skills -> $(SKILLS_DIR)/, rules -> $(RULES_DIR)/"
	@ls -1 $(SKILLS_DIR)/ 2>/dev/null || true
	@ls -1 $(RULES_DIR)/ 2>/dev/null || true

help:
	@echo "nodb Makefile"
	@echo ""
	@echo "Targets:"
	@echo "  test-nosql     build --check (lib+CLI), vet, strict tests, canonical fixtures"
	@echo "  bootstrap-no   download pinned no $(NO_VERSION) compiler into bin/"
	@echo "  fixture-check  verify stage1/stage3 fixtures against SQLite $(SQLITE)"
	@echo "  sync-agents    sync .agents/skills & .agents/rules from $(NO_LANG_REPO)"
	@echo ""
	@echo "Variables:"
	@echo "  NO=<path>      compiler binary (default: bin/no if present, else PATH)"
	@echo "  SQLITE=<path>  canonical sqlite3 (default: $(SQLITE))"
