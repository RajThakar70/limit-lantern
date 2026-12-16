#!/usr/bin/env bash
# Checks the release helpers (appcast, release-notes, sparkle-public-key, cask). Run from the repo root.
set -euo pipefail
fail=0
check() { local name="$1"; shift; if "$@"; then echo "ok   $name"; else echo "FAIL $name"; fail=1; fi; }
# Called indirectly by check.
# shellcheck disable=SC2329
has() { [[ "$1" == *"$2"* ]]; }
# shellcheck disable=SC2329
lacks() { [[ "$1" != *"$2"* ]]; }
repo="$PWD" tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

feed="$(scripts/appcast 1.2.3 42 'https://example.com/v1.2.3/App-1.2.3.zip' 1234 'abc==' 'https://example.com/tag/v1.2.3')"
check "appcast is valid XML" xmllint --noout - <<< "$feed"
check "appcast has the shown version" has "$feed" 'sparkle:shortVersionString>1.2.3<'
check "appcast has the build number" has "$feed" 'sparkle:version>42<'
check "appcast points at the zip" has "$feed" 'url="https://example.com/v1.2.3/App-1.2.3.zip"'
check "appcast carries the signature" has "$feed" 'sparkle:edSignature="abc=="'
check "appcast carries the length" has "$feed" 'length="1234"'
check "appcast links the notes" has "$feed" 'sparkle:releaseNotesLink>https://example.com/tag/v1.2.3<'

git -C "$tmp" init -q
commit() { git -C "$tmp" -c user.name=t -c user.email=t@t commit -q --allow-empty -m "$1"; }
commit '[ADD] a'; git -C "$tmp" tag v0.1.0
commit '[FIX] b'; git -C "$tmp" tag v0.2.0
notes2="$(cd "$tmp" && "$repo/scripts/release-notes" v0.2.0)"
notes1="$(cd "$tmp" && "$repo/scripts/release-notes" v0.1.0)"
check "notes list commits since the last tag" has "$notes2" '- [FIX] b'
check "notes leave out older commits" lacks "$notes2" '[ADD] a'
check "first release lists all commits" has "$notes1" '- [ADD] a'

openssl genpkey -algorithm ed25519 -out "$tmp/ed.pem"
seed="$(openssl pkey -in "$tmp/ed.pem" -outform DER | tail -c 32 | base64)"
pub="$(openssl pkey -in "$tmp/ed.pem" -pubout -outform DER | tail -c 32 | base64)"
check "public key comes from the signing key" test "$(printf '%s' "$seed" | scripts/sparkle-public-key)" = "$pub"

cask="$(scripts/cask 1.2.3 deadbeef)"
check "cask has the version" has "$cask" 'version "1.2.3"'
check "cask has the checksum" has "$cask" 'sha256 "deadbeef"'
check "cask installs the app" has "$cask" 'app "Limit Lantern.app"'
check "cask leaves updates to Sparkle" has "$cask" 'auto_updates true'
exit "$fail"
