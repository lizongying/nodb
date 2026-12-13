# nodb

A self-contained SQLite-compatible database engine written entirely in
[Nolang](https://github.com/lizongying/nolang). No SQLite FFI, no dependencies,
no GC — the engine lives under `nodb/` as a pure Nolang package.

**Documentation**: [lizongying.github.io/nodb](https://lizongying.github.io/nodb/)

The project is under active development; see
[COMPATIBILITY.md](nodb/COMPATIBILITY.md) for the exact implemented /
not-yet-implemented surface and the canonical oracle.

## Layout

```
workspace.noml              # registers the `nodb` package alias
Makefile                    # top-level gate + compiler bootstrap
nodb/
  main.no                   # CLI entry point (one-shot / REPL / -f)
  lib.no                    # public (internal-module) API surface
  package.noml
  COMPATIBILITY.md          # compatibility manifest + oracle + gates
  Makefile                  # package-local build / vet / test / fixture gate
  src/                      17 Nolang modules (codec, pager, b-tree, SQL, ...)
  tests/                    15 strict test files + stage1/stage3 fixtures
```

Imports use the package alias form `# nodb/src/<module>`; the alias is mapped
in `workspace.noml`, so module paths stay stable regardless of the compiler
version.

## Requirements

- A Nolang compiler `v0.4.63` (pinned). Either:
  - run `make bootstrap-no` to download the `no-llvm` build (with bundled LLVM)
    into `bin/`; or
  - pass `NO=/path/to/no` pointing at a `v0.4.63` compiler; or
  - put a `v0.4.63` `no` on `PATH`.
- SQLite `3.54.0` as the canonical oracle for fixture generation
  (`/usr/bin/sqlite3` by default; override with `SQLITE=<path>`).

The compiler release and the SQLite version are pinned because fixture output
must be byte-identical; other versions are rejected by the gate.

## Build and test

```bash
make bootstrap-no      # one time: fetch the pinned compiler
make test-nosql        # full gate
```

`make test-nosql` runs, in order:

1. `no build --check nodb/lib.no` — public package compiles;
2. `no vet nodb` — static vet (expects 0 errors);
3. `no test -timeout 120 nodb/tests` — every strict test file;
4. fixture check — regenerate `stage1` / `stage3` output with the pinned
   SQLite 3.54.0 and `diff` against the frozen `.expected` files.

A failing assertion must exit the process nonzero; a printed failure without a
nonzero exit is not a passing gate.

> The `no test` step sets `NOLANG_AST_CACHE_OFF=1`: batch directory runs have an
> intermittent AST-disk-cache race that can abort the `api.no` test. Disabling
> the cache makes the gate deterministic (4/4 consecutive green). The root
> cause lives in the compiler cache layer and is being tracked separately.

Individual targets:

```bash
make vet                       # vet only
make fixture-check             # SQLite oracle diff only
make sync-agents               # sync .agents/skills & .agents/rules from nolang
NO=/path/to/no make test-nosql  # use a specific compiler
```

## What is implemented

Values / affinity / comparison / truth, all 105 SQLite 3.54.0 result codes,
tokenizer, flat AST, parser, schema catalog, analyzer, in-memory executor,
expressions and aggregates, record + varint codec, pager with page cache,
B-tree (table leaf / interior / overflow), atomicity guarantees, and frozen
stage1 / stage3 differential fixtures against SQLite 3.54.0.

Transactions/journal, WAL, indexes, JOIN/CTE, public durable API, and the wider
built-in function surface are still in progress and tracked by the milestone
plan in `.agents/plans/nosql-completion.md`. Do not report them as supported.

## Releases

Pushing a `v*` tag runs `.github/workflows/release.yml`: the full gate above
must pass, then the release job cross-compiles the `nodb/main.no` CLI for six
platforms and packs the library. Each GitHub Release carries:

- `nodb-linux-amd64`, `nodb-linux-arm64`, `nodb-darwin-amd64`,
  `nodb-darwin-arm64`, `nodb-windows-amd64.exe`, `nodb-windows-arm64.exe`
  — the CLI binaries (built with the pinned `v0.4.63` compiler);
- `nodb-ast.zip` — the platform-independent precompiled AST package;
- `checksums-sha256.txt` — SHA-256 for every asset above.

### CLI

```bash
nodb 'SELECT 1'                       # one-shot: statement or ; batch
nodb -f script.sql                    # execute a SQL script
printf 'SELECT 1;\n' | nodb           # scriptable stdin
nodb                                  # REPL on a terminal (.quit to exit)
```

The engine is **in-memory only**: `open-db` treats its path argument as a
placeholder, so tables are discarded when the process exits. This CLI is for
trying SQL and diffing against `sqlite3`, not a drop-in replacement.

Known issue: the engine still leaks a small amount of heap on every
`DB.query`. The pinned v0.4.63 compiler fixed the two largest causes (a
mixed clone/move drop-suppression and missing owned-`%vec` leaf coverage on
`sql-node`/`token`). Measured with LeakSanitizer (`NOLANG_LEAK_DETECT=1`),
5000 `SELECT 1` calls leak **685,000 bytes in 25,000 allocations**, down from
3,495,000 / 50,000 on v0.4.62 (an 80% reduction; the v0.4.48-era baseline was
6.74 MB). A long-running REPL or large batch will still grow memory; the
remaining leaks are four smaller allocation sites under investigation.

### As a Nolang library

```bash
no add nodb:<tag>@github.com/lizongying/nodb
```

```nolang
# nodb/src/api
# nodb/src/btree
```

## License

Apache-2.0.
