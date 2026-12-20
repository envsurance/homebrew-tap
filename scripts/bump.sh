#!/usr/bin/env bash
# scripts/bump.sh (homebrew-tap)
# Writes Casks/envsurance.rb and Formula/envsurance-cli.rb for the latest release of envsurance/envsurance,
# when they are not at that release already.
#
#   bash scripts/bump.sh        from anywhere, with the GitHub CLI signed in or GH_TOKEN set
#
# .github/workflows/bump.yml runs it every day. Step by step:
#   1. reads the latest release of envsurance/envsurance. With none yet, there is nothing to do
#   2. stops when Casks/envsurance.rb is at that version already
#   3. downloads Envsurance-VERSION.dmg, envsurance.py and SHA256SUMS from the release
#   4. checks each against GitHub's attestation of the release, which an immutable release carries, so a
#      file swapped after the release was published is refused; then the dmg and the script against
#      SHA256SUMS
#   5. writes the cask and the formula from templates/, with the version and both SHA-256 filled in
# Prints bump=yes or bump=no, and version=VERSION when there is a release, and adds the same lines to
# $GITHUB_OUTPUT when it is set. Writes only the cask, the formula and a temporary folder it removes.
#
# Written for the bash that ships with macOS (3.2).

set -euo pipefail

REPO=envsurance/envsurance
ROOT=$(cd "$(dirname "$0")/.." && pwd)
CASK=Casks/envsurance.rb
FORMULA=Formula/envsurance-cli.rb

die() { printf 'bump: %s\n' "$*" >&2; exit 1; }
say() { printf 'bump: %s\n' "$*"; }
output() {
  printf '%s\n' "$1"
  if [ -n "${GITHUB_OUTPUT:-}" ]; then printf '%s\n' "$1" >> "$GITHUB_OUTPUT"; fi
}

command -v gh > /dev/null 2>&1 || die 'the GitHub CLI (gh) is missing'
WORK=$(mktemp -d "${TMPDIR:-/tmp}/bump.XXXXXX") || die 'mktemp failed'
trap 'rm -rf "$WORK"' EXIT

# 1. The latest release: published, and neither a draft nor a pre-release
if ! tag=$(gh release view --repo "$REPO" --json tagName --jq .tagName 2> "$WORK/view.txt"); then
  if grep -q -i 'release not found' "$WORK/view.txt"; then
    say "$REPO has no release yet: nothing to do"
    output bump=no
    exit 0
  fi
  cat "$WORK/view.txt" >&2
  die "could not read the latest release of $REPO"
fi
printf '%s\n' "$tag" | grep -q -E '^v[0-9]+\.[0-9]+\.[0-9]+$' ||
  die "the latest release of $REPO is tagged $tag, not vX.Y.Z"
version=${tag#v}
output "version=$version"

# 2. Already there
current=
if [ -f "$ROOT/$CASK" ]; then
  current=$(sed -n -E 's/^  version "([^"]*)"$/\1/p' "$ROOT/$CASK")
fi
if [ "$current" = "$version" ] && [ -f "$ROOT/$FORMULA" ] &&
  grep -q -F -e "/releases/download/$tag/envsurance.py\"" "$ROOT/$FORMULA"; then
  say "$CASK and $FORMULA are at $version already: nothing to do"
  output bump=no
  exit 0
fi
say "${current:-no version} in this tap, $version in the latest release"

# 3. The files of the release
dmg="Envsurance-$version.dmg"
gh release download "$tag" --repo "$REPO" --dir "$WORK" \
  --pattern "$dmg" --pattern envsurance.py --pattern SHA256SUMS ||
  die "could not download $dmg, envsurance.py and SHA256SUMS from $tag"
for file in "$dmg" envsurance.py SHA256SUMS; do
  [ -s "$WORK/$file" ] || die "the release $tag has no $file"
done

# 4. GitHub's attestation of the release, then SHA256SUMS
gh release verify "$tag" --repo "$REPO" > /dev/null ||
  die "the release $tag carries no valid attestation, which only an immutable release has. In" \
    'envsurance/envsurance, Settings, General, Releases: Enable release immutability, before publishing.'
for file in "$dmg" envsurance.py SHA256SUMS; do
  gh release verify-asset "$tag" "$WORK/$file" --repo "$REPO" > /dev/null ||
    die "$file does not match GitHub's attestation of $tag"
  say "$file matches GitHub's attestation of $tag"
done
sums=$(grep -c -E '^[0-9a-f]{64}  ' "$WORK/SHA256SUMS") || sums=0
[ "$sums" -eq 2 ] || die "SHA256SUMS of $tag should list 2 files, and it lists $sums"
(cd "$WORK" && shasum -a 256 -c SHA256SUMS) || die "the files of $tag do not match its SHA256SUMS"
dmg_sha=$(awk -v f="$dmg" '$2 == f { print $1 }' "$WORK/SHA256SUMS")
cli_sha=$(awk '$2 == "envsurance.py" { print $1 }' "$WORK/SHA256SUMS")
[ -n "$dmg_sha" ] || die "SHA256SUMS of $tag does not list $dmg"
[ -n "$cli_sha" ] || die "SHA256SUMS of $tag does not list envsurance.py"

# 5. The cask and the formula: a header of their own, then the template without its comment lines
render() {
  template=$1
  out=$2
  mkdir -p "$(dirname "$ROOT/$out")"
  {
    printf '# %s (homebrew-tap)\n' "$out"
    printf '# Written by scripts/bump.sh from %s for Envsurance %s.\n' "$template" "$version"
    printf '# Change the template, never this file.\n'
    awk 'body || !/^#/ { body = 1; print }' "$ROOT/$template" |
      sed -e "s/@VERSION@/$version/g" -e "s/@DMG_SHA256@/$dmg_sha/g" -e "s/@CLI_SHA256@/$cli_sha/g"
  } > "$WORK/rendered"
  if grep -q -E '@[A-Z0-9_]+@' "$WORK/rendered"; then
    die "$template holds a placeholder bump.sh does not fill in"
  fi
  mv "$WORK/rendered" "$ROOT/$out"
  say "wrote $out"
}
render templates/envsurance.rb.in "$CASK"
render templates/envsurance-cli.rb.in "$FORMULA"

output bump=yes
