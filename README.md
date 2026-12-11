# context-engine

context-engine is the top-level workspace that coordinates the graph crates in `context-stack`, the editor workspace in `context-editor`, the storage/FS crates in `memory-api`, local tool crates in `tools/`, and the repo-local configuration and install surfaces that bind them together.

## Getting Started

Before step 1, install Git, a Rust toolchain with `cargo` and `rustup`, and a
Bash shell (Git Bash on Windows). `scripts/install-deps.sh` installs `ripgrep`,
`rtk`, `trunk`, `cargo-llvm-cov` (and `llvm-tools-preview`), and `cargo-make`.

From a fresh clone, bootstrap everything with a single script:

```bash
bash bootstrap.sh
```

If a step fails, `bootstrap.sh` stops immediately and prints which step failed
and the exact command to re-run once the reported problem is fixed; every step
is safe to re-run, including `bootstrap.sh` itself.

`bootstrap.sh` runs the following steps in order; each can also be run
standalone for partial/advanced setups:

```bash
bash scripts/setup_git.sh
./scripts/install-deps.sh
./scripts/install-tools.sh --mcp
bash scripts/init.sh
bash scripts/verify-bootstrap.sh
```

## Copilot CLI MCP Configuration

Copilot CLI reads the repository-root [.mcp.json](.mcp.json). Start the CLI from
this repository root so the relative MCP environment paths (`.workflow-tools/session/...`)
resolve correctly.

## Repository Layout

| Child repo or folder | What it contains | Direct README |
| --- | --- | --- |
| [context-stack](context-stack/README.md) | Core hypergraph engine (`crates/`, `runtime/`, `legacy/`, `ngrams/`, `tools/`). | [context-stack/README.md](context-stack/README.md) |
| [context-editor](context-editor/Cargo.toml) | Editor `kernel` and `sandbox-app` crates. | — |
| [memory-api](memory-api/README.md) | Storage/FS crates (`fs-api`, `memory-fixtures`, `memory-matrix`) and `fs-cli`/`fs-mcp`. | [memory-api/README.md](memory-api/README.md) |
| [config](config/README.md) | Shared tracing and repository configuration. | [config/README.md](config/README.md) |
| [doc](doc/SUMMARY.md) | Technical documentation, `design/`, and `research/` notes. | [doc/SUMMARY.md](doc/SUMMARY.md) |
| `scripts/` | Setup, install, verification, submodule, and agent-hook scripts. | — |
| `tools/` | Local Rust utility crates (`tracing-analyzer`, `dungeon-crawler`). | — |
| `archive/` | Historical `transcripts/`, `duplication-reviews/`, and `benchmarks/`. | — |

context-stack child READMEs:

- [context-stack/runtime/context-api/README.md](context-stack/runtime/context-api/README.md)
- [context-stack/crates/context-trace/README.md](context-stack/crates/context-trace/README.md)
- [context-stack/crates/context-search/README.md](context-stack/crates/context-search/README.md)
- [context-stack/crates/context-insert/README.md](context-stack/crates/context-insert/README.md)
- [context-stack/crates/context-read/README.md](context-stack/crates/context-read/README.md)

## Installable Tools

The shared installer in [scripts/install-tools.sh](scripts/install-tools.sh) refreshes the executable Rust binaries and MCP servers used by this repository:

```bash
./scripts/install-tools.sh --mcp
```

The companion installers are:
- [scripts/install-deps.sh](scripts/install-deps.sh) — repo-wide developer dependencies.
- [scripts/install-extensions.sh](scripts/install-extensions.sh) — VS Code extension packaging/installation.

## Working With Submodules

[Getting Started](#getting-started) initializes submodules and attaches them to
their configured tracking branches. Once initialization completes, continue from
[context-stack/README.md](context-stack/README.md) and [memory-api/README.md](memory-api/README.md) for repository-local commands.

### Workflow Tools

`context-engine` consumes workflow-tool domain crates through their canonical
Git sources and invokes installed workflow-tool binaries (including viewers,
which now live in their dedicated repositories under `../workflow-tools/`).
Install the commit-pinned workflow-tools bundle before running commands that
require `install-ctl`, `session-capture-hook`, or an MCP transport.

## Workspace Validation

```bash
cargo test --workspace
cargo doc --workspace --open
```

- `cargo test --workspace` is documented in [The Cargo Book: cargo test](https://doc.rust-lang.org/cargo/commands/cargo-test.html).
- `cargo doc --workspace --open` is documented in [The Cargo Book: cargo doc](https://doc.rust-lang.org/cargo/commands/cargo-doc.html).
- Crate-specific validation entry points live in [context-stack/README.md](context-stack/README.md) and the child READMEs linked above.