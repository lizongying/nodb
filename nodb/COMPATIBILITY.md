# nodb Compatibility Manifest

## Status

`nodb` is a self-contained, Nolang-only SQLite-compatible engine under active
development. This manifest is intentionally explicit: an item is complete only
when the listed evidence exists. The package does **not** claim full SQLite
compatibility; see "Not yet implemented" for the remaining gaps.

## Canonical oracle

- SQLite version: `3.54.0`
- Canonical executable for fixture generation: `/usr/bin/sqlite3` (override with
  `make test-nosql SQLITE=<path>`)
- Verified version output:

  ```text
  3.54.0 2026-04-09 12:25:13 8fa8248e303219400c646a885e36dfc52eae33d83f4412e3f369b2be5373aapl (64-bit)
  ```

- `SELECT sqlite_version()` returns `3.54.0`.
- Other SQLite libraries, including the copy bundled with Python, are not the
  oracle for this project.

## Implemented and gated

Every row below is covered by a package-local test or a frozen differential
fixture; run them all with `make test-nosql` (see "Exit gates").

| Area | What is supported | Evidence |
| --- | --- | --- |
| Package | Nolang-only `nodb` package, no dependencies or SQLite link metadata | `package.noml`, `lib.no` |
| Values | NULL, INTEGER, FLOAT, TEXT, BLOB variants with typed accessors | `src/value.no`, `tests/value.no` |
| Affinity | Declared-type affinity classification and application | `src/value.no`, `tests/value.no` |
| Comparison | SQLite storage-class ordering, BINARY text/blob comparison | `src/value.no`, `tests/value.no` |
| Truth | SQL false / true / unknown truth values | `src/value.no`, `tests/value.no` |
| Errors | All 105 public SQLite 3.54.0 primary and extended result codes | `src/error.no`, `tests/error.no` |
| Tokenizer / AST | Token stream, flat AST nodes, and span metadata | `src/token.no`, `src/ast.no`, `tests/token.no`, `tests/ast.no` |
| Parser / analyzer | SELECT / INSERT / UPDATE / DELETE / CREATE TABLE statements, name resolution | `src/parser.no`, `src/analyzer.no`, `tests/parser.no`, `tests/analyzer.no` |
| Schema | Table catalog with column types and constraints | `src/schema.no`, `tests/executor.no` |
| Executor | In-memory SELECT, INSERT, UPDATE, DELETE; expressions and aggregates | `src/exec.no`, `src/ops.no`, `src/expr.no`, `src/select.no`, `tests/executor.no` |
| Codec | SQLite record + varint encode/decode | `src/codec.no`, `tests/codec.no`, `tests/canonical-record.no` |
| Pager / cache | Page read/write, page cache, commit, truncate | `src/pager.no`, `tests/pager.no` |
| B-tree | Table leaf / interior pages, cell pointers, fragmented free space, overflow chains | `src/btree.no`, `tests/btree.no` |
| Atomicity | Insert and mutation failure leave the in-memory database unchanged | `tests/insert-atomicity.no`, `tests/mutation-atomicity.no` |
| Differential | Engine output compared against the pinned SQLite oracle | `tests/differential.no`, stage1 / stage3 fixtures |
| Public API | In-memory `db-handle`: open/close, exec/query with params, prepare/run, changes counters | `src/api.no`, `lib.no`, `tests/api.no` |
| Strict tests | Counted assertions and nonzero process exit on failure | `src/test-support.no`, `tests/harness.no` |

The result-code lookup accepts names as written in `sqlite3.h` after removing the
`SQLITE_` prefix and retaining underscores, such as `CONSTRAINT_CHECK` and
`IOERR_CORRUPTFS`. Unknown, empty, and incorrectly cased names return
`SQLITE_ERROR`. Extended primary codes use `code & 255`;
`SQLITE_OK_LOAD_PERMANENTLY` remains successful.

## Not yet implemented

These gaps are present in the source and must not be reported as supported:

- CTE / WITH (`src/analyzer.no:127`, `src/select.no:385`) and JOIN
  (`src/select.no:402`) are explicit `.fail` branches.
- TRIGGER and ALTER TABLE parsing (`src/parser.no:1183`, `src/parser.no:1212`).
- BEGIN / COMMIT / ROLLBACK / SAVEPOINT / RELEASE / PRAGMA are no-ops in the
  executor (`src/exec.no:73-74`); CREATE INDEX / DROP INDEX / VIEW are rejected
  (`src/exec.no:76`).
- Rollback journal, savepoints, crash recovery, locking, and multi-process
  concurrency. `src/pager.no` only implements commit and truncate.
- WAL, shared memory, and checkpoints.
- Public durable API: `lib.no` now exports a `db-handle` API
  (`open-db` / `open-memory` / `exec` / `exec-with` / `query` / `query-with` /
  `prepare` / `run-program` / `bind` / `changes` / `total-changes` /
  `last-insert-rowid`) backed by the in-memory engine, but it has **no durable
  backend** yet — `open-db(path, ...)` ignores `path` until stage 3+.
- Built-ins beyond the stage3 surface: date/time, math, JSON, FTS, RTree,
  window functions, LIKE / GLOB, and wider scalar coverage.
- Generated columns, foreign keys, attached databases, and conflict handling.
- Durable browser / WASM host VFS and legacy facade cutover.

## Canonical fixtures

`tests/fixtures/stage1.sql` pins version reporting, storage classes, NULL, BLOB
bytes, 64-bit integer preservation, ordering, and declared-type affinity.
`tests/fixtures/stage3.sql` pins expressions, aggregates, and DML against the
same oracle. Frozen outputs are `stage1.expected` and `stage3.expected`.

Regenerate and compare from the repository root:

```bash
mkdir -p tmp/nosql-fixtures
/usr/bin/sqlite3 --version
for stage in stage1 stage3; do
  /usr/bin/sqlite3 :memory: \
    ".read nodb/tests/fixtures/$stage.sql" \
    > "tmp/nosql-fixtures/$stage.actual"
  diff -u "nodb/tests/fixtures/$stage.expected" \
    "tmp/nosql-fixtures/$stage.actual"
done
```

The same check is available as:

```bash
make -C nodb fixture-check
```

That target rejects any oracle version other than `3.54.0`.

## Exit gates

Run from the repository root:

```bash
make test-nosql
```

This builds `lib.no`, vets the package, runs every package-local test with a
120-second per-test timeout, and verifies both canonical fixtures against
SQLite 3.54.0. A failed assertion must terminate the test process nonzero;
printing a failure without exiting nonzero is not a passing gate.

The gate is mirrored by the `nosql-test` job in `.github/workflows/test.yml`.
Passing these gates establishes the current baseline only; the remaining
features listed above are tracked as separate milestones.
