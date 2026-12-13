ROOT    := $(abspath ..)
NO      ?= $(ROOT)/bin/no
SQLITE  ?= /usr/bin/sqlite3
# The v0.4.62 AST disk cache can serve stale modules after source edits;
# keep the whole gate deterministic instead of only the test step.
export NOLANG_AST_CACHE_OFF := 1

.PHONY: test-nosql vet fixture-check

test-nosql:
	mkdir -p $(ROOT)/tmp
	cd $(ROOT) && $(NO) build --check nodb/lib.no
	cd $(ROOT) && $(NO) build --check nodb/main.no
	cd $(ROOT) && $(NO) vet nodb
	cd $(ROOT) && $(NO) test -timeout 120 nodb/tests
	$(MAKE) fixture-check SQLITE="$(SQLITE)"

vet:
	cd $(ROOT) && $(NO) vet nodb

fixture-check:
	@version="$$($(SQLITE) --version)"; \
	case "$$version" in \
		3.54.0\ *) ;; \
		*) echo "fixture-check requires canonical SQLite 3.54.0, got: $$version" >&2; exit 1 ;; \
	esac
	@mkdir -p ../tmp/nosql-fixtures
	$(SQLITE) :memory: '.read tests/fixtures/stage1.sql' > ../tmp/nosql-fixtures/stage1.actual
	diff -u tests/fixtures/stage1.expected ../tmp/nosql-fixtures/stage1.actual
	$(SQLITE) :memory: '.read tests/fixtures/stage3.sql' > ../tmp/nosql-fixtures/stage3.actual
	diff -u tests/fixtures/stage3.expected ../tmp/nosql-fixtures/stage3.actual
	@echo "CANONICAL STAGE 1 AND STAGE 3 FIXTURES PASSED"
