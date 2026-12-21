# dzong-labs

What the dzong-labs repositories share: notes, policies, logos, docs and scripts.

## The repositories

- [Tsong](https://github.com/dzong-labs/tsong): an API gateway and RFC 8693 token exchange issuer.
- [Sungma](https://github.com/dzong-labs/Sungma): a Zanzibar-style relationship-based access control (ReBAC) service.
- [Bounded-clock](https://github.com/dzong-labs/bounded-clock): a clock whose readings bound actual time.
- [Shinje](https://github.com/dzong-labs/Shinje): a risk-adaptive access control system.

## The standard

Every repository is held to the standard tsong holds for its [OpenSSF Best Practices badge](https://www.bestpractices.dev/projects/16914): silver, and as much of gold as it can meet. Each one has the same repository settings and rulesets, signed-off commits checked by a DCO workflow, CodeQL and Scorecard, Dependabot, and releases signed with build-provenance attestations.

## Proofs

Some promises can't be covered by tests, such as a clock never missing actual time. We prove those in [Lean](https://lean-lang.org/) with assume-guarantee reasoning. We write the guarantees first, from what the repository owes its users, along with the assumptions they rest on. Then we prove the code meets each guarantee under those assumptions, for every input. Each assumption is a hypothesis the proof states. Bounded-clock's proofs are in its `proofs/` directory.

## Layout

- `docs/`: notes and policies. [todo.md](docs/todo.md) holds the open work, and [bestpractices/](docs/bestpractices/) each repository's badge answers, ready to paste in when it registers.
- `assets/`: logos.
- `scripts/new-repo.sh`: creates a repository that meets the standard, or checks one; see below.

## New repositories

A new repository starts from two pieces, because a GitHub template repository copies files and nothing else:

- [dzong-labs/template](https://github.com/dzong-labs/template) holds the files: the license, the community files (CONTRIBUTING, CODE_OF_CONDUCT, SECURITY, GOVERNANCE, ROADMAP), the issue and pull request templates, the DCO hook, `scripts/dco.sh`, and the DCO, CodeQL, Scorecard, Dependabot and release workflows. Its `rust/` folder is an optional layer for a Rust crate: a starter crate with tsong's lints, `rust.yml`, CodeQL for Rust, `deny.toml`, `rust-toolchain.toml` and the cargo hooks.
- `scripts/new-repo.sh` applies what a template can't carry:
  - repository settings: squash-only merges with auto-merge and branch deletion, Discussions and the wiki, web commit sign-off, immutable releases, and private vulnerability reporting
  - the `dzong-labs` code security configuration
  - the `main` ruleset, with its required checks, branches up to date before merging, and a merge queue
  - the `release tags` ruleset
  - a project copied from tsong's

### Creating a repository

```sh
scripts/new-repo.sh <name> "<description>" [--rust] [--private] [--dry-run]
```

The script creates `dzong-labs/<name>` from the template, applies the settings, and opens a pull request that fills in the placeholders (`{{repo}}`, `{{Repo}}`, `{{crate}}`, `{{description}}` and `{{date}}`). With `--rust`, that pull request also moves the `rust/` layer to the root. Merge the pull request, then run the script again: the required checks follow the workflows on `main`, so they are added only once those workflows have merged.

- **Required checks:** `dco` always, `Analyze (<language>)` for each CodeQL language, and the name of each gate job, a job whose id ends in `passed`, such as `passed` or `proofs passed`.
- **Merge queue:** squash merges, up to five pull requests at a time, each of which must pass its required checks. A queued pull request waits for its checks on the `merge_group` event, so the script adds the queue only once every workflow that reports a required check runs on it, and until then reports the workflows that don't as drift.
- **`--private`:** it skips the rulesets, which need GitHub Team on a private repository, and private vulnerability reporting, which GitHub offers on public repositories only.
- **`--dry-run`:** it prints each change instead of making it.

### Keeping a repository at the standard

```sh
scripts/new-repo.sh --check <name> [--rust]
```

`--check` reports drift from the standard and changes nothing. It also reports a DCO hook, `dco.sh` or DCO workflow that isn't byte-identical to the template's. Running the create command on an existing repository fixes the drift: settings directly, and files through a pull request.
