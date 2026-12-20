# Changelog

All notable changes to the nodb project are recorded here.

## v0.1.11

- build(toolchain): bump pinned compiler to v0.4.81 (Makefile, CI, package metadata, docs)
- fix(src): adapt to v0.4.81 checker — match `?no` raw-fs results with `nil`/`err` instead of `ok` in pager, rename a local shadowing the `number` module in codec, and replace an undefined `id` in the create-table flags assignment
- ci(release): notify nohub after release via the shared nolang action

## v0.1.10

- build(toolchain): bump pinned compiler to v0.4.63, which fixes the two largest `DB.query` heap leaks (mixed clone/move drop suppression and missing owned-`%vec` leaf coverage on `sql-node`/`token`); Makefile, CI, package metadata, docs
- docs: re-measured LeakSanitizer figure — 5000 `SELECT 1` calls now leak 685,000 bytes / 25,000 allocations, down from 3,495,000 / 50,000 on v0.4.62 (80% reduction)

## v0.1.9

- refactor(cli): move the CLI entry from root `main.no` into the package as `nodb/main.no`; update gate, release workflow, and docs paths
- build(toolchain): bump pinned compiler to v0.4.62 (Makefile, CI, package metadata, docs)

## v0.1.8

- fix(cli): rename top-level `Failed` to `FAILED` for the v0.4.60 global-naming rule (release build was failing)
- build(gate): add `main.no` to the gate's `build --check` so CLI-entry regressions are caught before release

## v0.1.7

- build(toolchain): bump pinned compiler to v0.4.60 (Makefile, CI, package metadata, docs)
- refactor(src): qualify cross-module calls and export the helpers v0.4.60 requires
- fix(btree): work around v0.4.60 codegen issues in overflow-write and payload checks
- build(gate): disable the AST disk cache for the whole gate so local runs are deterministic

## v0.1.6

- fix(ci): enable `no pack` in the release workflow so `nodb-ast.zip` is published

## v0.1.5

- build(toolchain): bump pinned compiler to v0.4.49 (explicit `self` for receiver mutation)
- refactor(src): declare explicit `self` on methods that mutate their receiver for v0.4.49
- feat(docs): add a static HTML documentation homepage with GitHub Pages deployment
- feat(cli): publish cross-platform CLI binaries alongside the AST package

## v0.1.4

- build(toolchain): bump pinned compiler to v0.4.48 for MIR field-read borrow fix
- fix(runtime): resolve Linux double-free in the public API via compiler ownership fix

## v0.1.3

- build(toolchain): pin the compiler to v0.4.46 in Makefile, CI workflows and README
- fix(tests): copy container values explicitly in the B-tree test for v0.4.46 alias-transfer semantics

## v0.1.2

- fix(build): create the tmp directory before running the package gate
- fix(api): avoid double-owning the result buffer in exec and exec-with

## v0.1.1

- fix(ci): check SQLite 3.54.0 by version prefix instead of host-specific build string

## v0.1.0

- feat(engine): migrate the SQLite-compatible Nolang engine into a standalone nodb package
- feat(api): add public database handle API for exec, query, prepare, bind and change counters
- fix(btree): repair page layout, varint handling and byte-safe reads for SQLite parity
- test(nodb): add 16 test files and SQLite 3.54.0 differential fixtures
- build(ci): add pinned test gate and tag-driven release workflow publishing the AST package
- chore(tooling): add workspace mapping, root Makefile targets and sync-agents support
