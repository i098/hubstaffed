# Contributing to Hubstaffed

Read the [code of conduct](CODE_OF_CONDUCT.md) and [report security issues privately](SECURITY.md).
For a large change, [open an issue](https://github.com/i098/hubstaffed/issues/new/choose) first to agree on scope.

## Make a change

1. Follow the [setup guide](setup.md) for prerequisites.
2. [Fork Hubstaffed](https://github.com/i098/hubstaffed/fork), clone your fork and create a branch with `git switch -c fix/overnight-schedule` or another descriptive name.
3. Keep the change focused and add a regression test for a bug fix.
4. Update the [usage guide](docs/usage.md) or setup instructions and affected translations if behavior changes.

## Check your work

Run these commands from the repository root for code changes:

```sh
bash scripts/test.sh
bash scripts/build.sh
```

The tests run offline and the build creates `.build/Hubstaffed.app` without installing it.
Run `bash scripts/dmg.sh` to rebuild the app and create a verified `.build/Hubstaffed-arm64.dmg` and its SHA-256 checksum.
Use fictional data in tests.
Only test live timer changes with permission, since they can affect recorded work time.
For documentation changes, check the links and instructions.

## Open a pull request

Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) for commits and the pull request title, for example `fix: stop overnight timers on the following day`.
Push your branch to your fork, open a pull request against the default branch and link the issue if one exists.
Describe the result of each check without posting logs, CLI output or private data.
By contributing, you agree to license your work under the [MIT License](LICENSE).
