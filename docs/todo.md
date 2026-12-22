# dzong-labs todo

Bringing every dzong-labs repo to tsong's OpenSSF Best Practices standard (silver, 83% of gold), then making new repos start there. The badge answers for each repo are in [bestpractices/](bestpractices/), ready to paste in on registration.

## Maintainer

- [ ] Give leirv admin on each repo, or make them an organization owner. `access_continuity` is unmet in every repo until someone besides the maintainer can manage issues, merge pull requests and cut releases.
- [ ] Sign and push `v0.1.0` on bounded-clock, then on Sungma (`git tag -s v0.1.0`), and publish each draft release once its workflow finishes.
- [ ] After Sungma's first release, make its container image public. ghcr.io is GitHub's container image registry, where the release workflow pushes Sungma's image. A new package under an organization starts out private: open https://github.com/orgs/dzong-labs/packages, select "sungma", then Package settings, then Change visibility.
- [ ] Register bounded-clock, Sungma and Shinje on bestpractices.dev, paste in the answers from [bestpractices/](bestpractices/), then add each badge to the README beside the Scorecard badge. Shinje can't reach passing until it has code and tests.

## Claude

- [ ] Update each repo's GOVERNANCE "Continuity" section once the second person has admin or owner rights. Name them and their role, and say they can manage issues, merge pull requests and cut releases, signing releases with their own key. tsong's section must also drop its successor-setting claim: GitHub's successor setting covers repos owned by a personal account, not an organization's. Then change each repo's `access_continuity` badge answer to Met, citing that section.
- [ ] Open good-first-issue issues on bounded-clock and Shinje, in their new projects. bounded-clock candidates: the ROADMAP's benchmark and container-platform checks, and seed corpora for the fuzz targets.
- [ ] Sungma problem-list errors pull request: `Namespace::new` and the lang parsers fail with an error type instead of a bare `Vec`, so tests drop their formatting helpers. In progress.
- [ ] Fill in Sungma's `test_branch_coverage80` figure from its first weekly run.
- [ ] Split Sungma into `sungma-*` repositories, tracked by epic [Sungma #298](https://github.com/dzong-labs/Sungma/issues/298). sungma-check ([#301](https://github.com/dzong-labs/Sungma/issues/301)) is extracted first, then sungma-lang ([#300](https://github.com/dzong-labs/Sungma/issues/300)); the clock is done, in bounded-clock. Each new repo starts from the template repo and [scripts/new-repo.sh](../scripts/new-repo.sh) at the OpenSSF standard.

## Optional

- [ ] Deferred (2026-12-02): publishing bounded-clock on crates.io. The name was free on that date. The nearest existing crates are AWS's `clock-bound` and `clock-bound-client`, which need the ClockBound daemon and chrony running on the host.

- [ ] Offer AES-128-GCM-SIV (NTS AEAD id 30) beside AES-SIV-CMAC-256 in bounded-clock's `nts.rs`, to meet `crypto_algorithm_agility`, after bounded-clock #3 merges.

## Done

- 2026-12-02: the `dzong-labs` code security configuration (Dependabot alerts and security updates, secret scanning with push protection, private vulnerability reporting, CodeQL default setup off) is enforced on all four repos and is the default for new ones.
- 2026-12-02: tsong #109 signs off as the committer alongside other sign-offs, and hardens dco.sh and the release build's CFLAGS. The same hook and DCO check are in this repository.
- 2026-12-02: bounded-clock #8, Shinje #3 and Sungma #272 restore the committer sign-off and drop `--clobber`; all five repositories' hook, dco.sh and DCO workflow are identical to tsong's.
- 2026-12-02: Sungma #273 holds tests to the restriction lints, as tsong and bounded-clock do.
- 2026-12-03: tsong #111, bounded-clock #11, Sungma #274 and Shinje #4 refuse a tag that already has a release before building or signing.
- 2026-12-03: [dzong-labs/template](https://github.com/dzong-labs/template) holds the shared files, with an optional `rust/` layer, and [scripts/new-repo.sh](../scripts/new-repo.sh) creates a repository from it and applies the standard, or reports drift with `--check`.
