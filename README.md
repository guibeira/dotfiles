# Dotfiles

## Rust builds in Git worktrees

[Worktrunk](https://worktrunk.dev/) manages worktrees. [BloodTree](https://github.com/sergiofilhowz/bloodtree)
shares existing build files. The interactive Zsh function in [zsh/.zshrc](zsh/.zshrc)
selects [Forge](https://github.com/0xtlt/forge) when its backend matches the active
Rust compiler. Other builds use Cargo and any wrapper configured in Cargo.

### Install the tools

Start with Git, Zsh, curl, a native C/C++ toolchain and [rustup](https://rustup.rs/).
These commands reproduce the tested versions on x86-64 Linux and Apple Silicon macOS.
Review the upstream installers before running them. Forge can install a Rust toolchain.

```sh
cargo install --locked worktrunk --version 0.69.0
cargo install --locked sccache --version 0.17.0
curl -fsSL https://raw.githubusercontent.com/sergiofilhowz/bloodtree/v0.3.0/install.sh |
  BLOODTREE_RELEASE=https://github.com/sergiofilhowz/bloodtree/releases/download/v0.3.0 sh
curl -fsSL https://raw.githubusercontent.com/0xtlt/forge/v0.2.4/install.sh |
  sh -s -- --version v0.2.4
```

Make the executables available in Zsh before the Worktrunk initialization.

```sh
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.forge/bin:$PATH"
```

### Connect the dotfiles

From this repository's root, preview the links with GNU Stow, then apply them.
If you already have a Zsh configuration, merge the Worktrunk initialization
and the `cargo()` function from [zsh/.zshrc](zsh/.zshrc) into it. In that case,
omit `zsh` from both commands. Review the rest of the shell file for local paths.

```sh
stow --no-folding --target="$HOME" --simulate --verbose worktrunk zsh
stow --no-folding --target="$HOME" worktrunk zsh
```

With a custom `XDG_CONFIG_HOME`, link [worktrunk/.config/worktrunk](worktrunk/.config/worktrunk)
under that directory instead. Merge any existing Worktrunk settings first.
The [hook](worktrunk/.config/worktrunk/bloodtree/hook) handles adoption, remounting
and cleanup. Running `bloodtree setup` is unnecessary for this workflow.

For [sccache](https://github.com/mozilla/sccache), add this key to the existing
`[build]` table in `~/.cargo/config.toml`, or create the table if absent.

```toml
[build]
rustc-wrapper = "sccache"
```

Leave `RUSTC_WRAPPER` unset so Zsh can choose Forge. Review the paths and disk
budget in [cargo](cargo/.cargo/config.toml) and [sccache](sccache/.config/sccache/config)
before linking those packages. Both contain machine-specific storage settings.

### Choose how worktrees share files

- **APFS, Btrfs or reflink-enabled XFS** — Build once in the main checkout.
  Keep build files in the ignored `target/` directory so BloodTree can clone them.
  Use a trusted checkout because ignored files can include local settings.
- **Linux ext4** — Provide `fuse-overlayfs`, `fusermount3`, GNU coreutils, `flock`
  and access to `/dev/fuse`. Run the following once in the main checkout of a
  Cargo project with a committed lockfile. Use the same build flags in the worktree.

```sh
seed=$(mktemp -d "$HOME/.rust-build-seed.XXXXXXXX") &&
  CARGO_BUILD_BUILD_DIR="$seed" cargo build --locked &&
  git config --local bloodtree.overlaySeed "$seed"
```

Keep the seed outside the checkout and unchanged until every worktree using it
has been removed. Keep its parent writable. Each worktree gets a private writable
layer and its own final binaries. A project-level `build.build-dir` or an exported
`CARGO_BUILD_BUILD_DIR` can override the hook. Without reflinks or a configured
seed, the hook leaves the new checkout alone.

### Verify in a fresh interactive Zsh

From a Rust repository with a committed lockfile, use a new branch name.

```sh
rustup show active-toolchain
toolchain=$(rustup show active-toolchain | cut -d' ' -f1)
FORGE_OFFLINE=1 forge "+$toolchain" doctor
wt switch --create check-rust-cache
cargo build --locked
cargo build --locked
wt remove --foreground
```

The doctor check can fail for an unsupported compiler. The Zsh function probes
the same compiler for `build`, `check`, `run`, `test` and `clippy`. It preserves
project pins and passes release builds, explicit profiles, targets, compiler
overrides and CI through to Cargo. A failed build is never retried automatically.

Use `command cargo build` to bypass Forge once. To opt out for a repository,
run `git config --local forge.development false`. Restore automatic selection
with `git config --local --unset forge.development`. Use `wt remove` so the
cleanup hooks can detach and remove private layers.
