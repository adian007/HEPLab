# Contributing to HEPLab

HEPLab is an educational workbench. A change is welcome when its physics scope
is stated and can be checked.

## Set up

Use `uv` 0.12.1, Python 3.12 and the Rust toolchain in `rust-toolchain.toml`.

```sh
uv sync --locked --python 3.12 --extra analysis --extra serve --extra dev
```

## Before opening a pull request

```sh
uv run --no-sync python -m pytest
uv run --no-sync ruff check src tests tools desktop mobile
uv run --no-sync ruff format --check src tests tools desktop mobile
uv run --no-sync mypy src
node --test "web/tests/*.test.mjs"
cargo test --locked --manifest-path kernels/physics-core/Cargo.toml
cargo test --locked --manifest-path kernels/portable/Cargo.toml
```

The desktop, mobile and web builds are described in
`docs/engineering/windows-workbench-package.md`, `mobile/README.md` and
`web/README.md`.

## Scientific rules

- State units, the model's domain and what it leaves out.
- Declare a tolerance before you look at the result it judges.
- Keep a failing validation visible. Do not tune a selection or threshold on
  held-out data.
- Call a synthetic object synthetic and a predicted crossing predicted.
- Do not commit event data, signing keys or local paths.

Contributions are licensed under Apache-2.0.
