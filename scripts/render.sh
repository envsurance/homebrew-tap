#!/usr/bin/env bash
# scripts/render.sh (homebrew-tap)
# Writes the cask or the formula from its template: a header of its own, then the template without its
# comment lines, with the version and the SHA-256 filled in. scripts/bump.sh writes the real files with it, and
# .github/workflows/check.yml writes them again on every pull request, to check the templates.
#
#   bash scripts/render.sh ROOT TEMPLATE OUT VERSION DMG_SHA256 CLI_SHA256
#
#   ROOT      the tap's folder; TEMPLATE and OUT are paths inside it, such as templates/envsurance.rb.in and
#             Casks/envsurance.rb
#   VERSION   the release, such as 0.9.0
#   DMG_SHA256, CLI_SHA256   the SHA-256 of Envsurance-VERSION.dmg and of envsurance.py, 64 hex digits each
#
# Fails when the template holds a placeholder it does not fill in. Writes OUT and nothing else.
#
# Written for the bash that ships with macOS (3.2).

set -euo pipefail

die() { printf 'render: %s\n' "$*" >&2; exit 1; }

[ "$#" -eq 6 ] || die 'usage: bash scripts/render.sh ROOT TEMPLATE OUT VERSION DMG_SHA256 CLI_SHA256'
root=$1
template=$2
out=$3
version=$4
dmg_sha=$5
cli_sha=$6

printf '%s\n' "$version" | grep -q -E '^[0-9]+\.[0-9]+\.[0-9]+$' || die "the version has to be X.Y.Z, not $version"
for sha in "$dmg_sha" "$cli_sha"; do
  printf '%s\n' "$sha" | grep -q -E '^[0-9a-f]{64}$' || die "a SHA-256 has to be 64 hex digits, not $sha"
done
[ -f "$root/$template" ] || die "there is no template at $root/$template"

work=$(mktemp "${TMPDIR:-/tmp}/render.XXXXXX") || die 'mktemp failed'
trap 'rm -f "$work"' EXIT
{
  printf '# %s (homebrew-tap)\n' "$out"
  printf '# Written by scripts/bump.sh from %s for Envsurance %s.\n' "$template" "$version"
  printf '# Change the template, never this file.\n'
  awk 'body || !/^#/ { body = 1; print }' "$root/$template" |
    sed -e "s/@VERSION@/$version/g" -e "s/@DMG_SHA256@/$dmg_sha/g" -e "s/@CLI_SHA256@/$cli_sha/g"
} > "$work"
if grep -q -E '@[A-Z0-9_]+@' "$work"; then
  die "$template holds a placeholder render.sh does not fill in"
fi
mkdir -p "$(dirname "$root/$out")"
mv "$work" "$root/$out"
printf 'render: wrote %s\n' "$out"
