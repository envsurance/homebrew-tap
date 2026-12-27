<!-- README.md (homebrew-tap) -->
# Envsurance for Homebrew

The Homebrew tap of [Envsurance](https://github.com/envsurance/envsurance), which keeps encrypted, dated backups of the .env files and keys on your Mac.

## Install

Envsurance is a public beta. Its first release is 0.9.0, and the tap offers each release within a day.

```bash
brew install envsurance/tap/envsurance
```

installs the Mac app, for macOS 15 or later, and

```bash
brew install envsurance/tap/envsurance-cli
```

installs the command line version as `envsurance`, on a Mac or on Linux, with age and Python.

The first time, Homebrew asks whether to trust what it is about to load, as it does for everything that isn't its own. Press `y` to go on. `brew upgrade` doesn't ask again.

## How it stays current

Every day [a workflow](.github/workflows/bump.yml) reads the latest release of envsurance/envsurance. When the tap is behind, it downloads the release's files and checks each one against GitHub's attestation of the release and against the release's `SHA256SUMS`. Then it writes `Casks/envsurance.rb` and `Formula/envsurance-cli.rb` from the templates in [`templates`](templates), checks them with `brew style` and `brew audit`, installs the command line version on Linux and the app on a Mac, runs the formula's test, and opens a pull request with the two files.

To change the cask or the formula, change its template. The next release writes the files in `Casks` and `Formula` again.

Every pull request, the ones the workflow opens included, passes [one check](.github/workflows/check.yml), "typecheck, lint, test", before it is merged: the cask and the formula are written again from the templates and checked with `brew style` and `brew audit`. It runs on Linux, so a merge never waits for one of GitHub's Macs. Pull requests are merged as one squashed commit. When GitHub has no Mac for the daily run within 15 minutes it stops the run, and [another workflow](.github/workflows/retry.yml) puts it back in the line.
