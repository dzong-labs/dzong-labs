# Contributing

This repository holds what the dzong-labs repositories share. Each code repository has its own CONTRIBUTING.md for its code.

## Proposing a change

Send a pull request against `main`. Each pull request is squashed into one commit, so its title becomes the commit message: write it in the imperative and say what changes.

Enable the hooks once per clone:

```sh
git config core.hooksPath .githooks
```

## License

This repository is licensed under [Apache-2.0](LICENSE). By sending a pull request you agree that your contribution is licensed under the same terms, as section 5 of the license says.

Each commit must be signed off under the [Developer Certificate of Origin](https://developercertificate.org): a `Signed-off-by` line with your name and email certifies that you have the right to submit the change under the project's license. `git commit -s` adds the line, and so does the prepare-commit-msg hook in `.githooks`. A commit without its author's sign-off fails the `DCO` check.
