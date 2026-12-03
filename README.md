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
- `scripts/new-repo.sh`: creates a repository from [dzong-labs/template](https://github.com/dzong-labs/template) and applies the standard: squash-only merges with auto-merge and branch deletion, Discussions and the wiki on, web commit sign-off, immutable releases, private vulnerability reporting, the `dzong-labs` code security configuration, the `main` and `release tags` rulesets, and a project copied from Tsong's. It opens a pull request that fills in the template's placeholders, `{{repo}}`, `{{Repo}}`, `{{crate}}`, `{{description}}` and `{{date}}`. `--rust` also moves the template's `rust/` layer to the root: a starter crate with tsong's lints, `rust.yml`, CodeQL for Rust, a release that adds the packaged crate, `deny.toml`, `rust-toolchain.toml` and the cargo hooks. Run again on an existing repository, it fixes drift, and a DCO hook, `dco.sh` or DCO workflow that isn't byte-identical to the template's comes back in the same kind of pull request; `--check` only reports drift. A private repository gets no rulesets, which need GitHub Team on a private repository, and no private vulnerability reporting, which GitHub offers on public repositories only. `--dry-run` prints each change instead of making it.

  ```sh
  scripts/new-repo.sh <name> "<description>" [--rust] [--private] [--dry-run]
  scripts/new-repo.sh --check <name> [--rust]
  ```

  The required checks follow the repository's own workflows: `dco` always, `Analyze (<language>)` for each CodeQL language, and `passed` where a workflow has that gate job.
