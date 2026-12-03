# dzong-labs todo

Bringing every dzong-labs repo to tsong's OpenSSF Best Practices standard (silver, 83% of gold), then making new repos start there. The badge answers for each repo are in [bestpractices/](bestpractices/), ready to paste in on registration.

## Maintainer

- [ ] Give leirv admin on each repo, or make them an organization owner. `access_continuity` is unmet in every repo until someone besides the maintainer can manage issues, merge pull requests and cut releases.
- [ ] Sign and push `v0.1.0` on bounded-clock, then on Sungma (`git tag -s v0.1.0`), and publish each draft release once its workflow finishes.
- [ ] After Sungma's first release, make its container image public. ghcr.io is GitHub's container image registry, where the release workflow pushes Sungma's image. A new package under an organization starts out private: open https://github.com/orgs/dzong-labs/packages, select "sungma", then Package settings, then Change visibility.
- [ ] Register bounded-clock, Sungma and Shinje on bestpractices.dev, paste in the answers from [bestpractices/](bestpractices/), then add each badge to the README beside the Scorecard badge. Shinje can't reach passing until it has code and tests.
- [ ] Merge the Sungma test-lints pull request when its checks pass.

## Claude

- [ ] Sungma test-lints pull request: the restriction lints (unwrap, expect, panic, indexing) apply to tests too, as in tsong and bounded-clock. In progress.
- [ ] Merge the three pull requests that restore tsong's sign-off hook (as the committer) and drop `--clobber` from the draft re-upload in bounded-clock, Shinje and Sungma, so every repository's hook and DCO check match tsong's.
- [ ] Update each repo's GOVERNANCE "Continuity" section once the second person has admin or owner rights. Name them and their role, and say they can manage issues, merge pull requests and cut releases, signing releases with their own key. tsong's section must also drop its successor-setting claim: GitHub's successor setting covers repos owned by a personal account, not an organization's. Then change each repo's `access_continuity` badge answer to Met, citing that section.
- [ ] Open good-first-issue issues on bounded-clock and Shinje, in their new projects. bounded-clock candidates: the ROADMAP's benchmark and container-platform checks, and seed corpora for the fuzz targets.
- [ ] Fill in Sungma's `test_branch_coverage80` figure from its first weekly run.
- [ ] Once the pull requests settle, build a `dzong-labs/template` repo from the shared files, and a `new-repo.sh` that creates a repo from it and applies:
  - squash-only merges, auto-merge, and branches deleted after merge
  - Discussions on
  - secret scanning and push protection
  - immutable releases
  - the `main` and `release tags` rulesets, with the repo-admin bypass on tags (organization rulesets need GitHub Team; the organization is on the free plan)
  - required checks
  - a linked project copied from Tsong's

## Optional

- [ ] Deferred (2026-12-02): publishing bounded-clock on crates.io. The name was free on that date. The nearest existing crates are AWS's `clock-bound` and `clock-bound-client`, which need the ClockBound daemon and chrony running on the host.

- [ ] Offer AES-128-GCM-SIV (NTS AEAD id 30) beside AES-SIV-CMAC-256 in bounded-clock's `nts.rs`, to meet `crypto_algorithm_agility`, after bounded-clock #3 merges.

## Done

- 2026-12-02: the `dzong-labs` code security configuration (Dependabot alerts and security updates, secret scanning with push protection, private vulnerability reporting, CodeQL default setup off) is enforced on all four repos and is the default for new ones.
- 2026-12-02: tsong #109 signs off as the committer alongside other sign-offs, and hardens dco.sh and the release build's CFLAGS. The same hook and DCO check are in this repository.
