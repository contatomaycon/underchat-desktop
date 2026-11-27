#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

if [[ $# -ne 4 ]]; then
  fail 'Usage: build-apt-repository.sh VERSION APPLICATION.deb META.deb SITE_DIR'
fi

version=$1
app_deb=$2
meta_deb=$3
site=$4
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail 'Expected a stable package version.'
[[ -n "${UNDERCHAT_APT_SIGNING_KEY:-}" ]] || fail 'UNDERCHAT_APT_SIGNING_KEY is required.'
[[ ! -e "$site/apt" ]] || fail 'The APT output directory must be new.'

verify_package() {
  local path=$1
  local name=$2
  [[ "$(dpkg-deb -f "$path" Package)" == "$name" &&
    "$(dpkg-deb -f "$path" Version)" == "$version" &&
    "$(dpkg-deb -f "$path" Architecture)" == amd64 ]] ||
    fail "Expected package $name $version (amd64) in $path."
}

verify_package "$app_deb" underchat-desktop
verify_package "$meta_deb" underchat
[[ "$(dpkg-deb -f "$meta_deb" Depends)" == "underchat-desktop (>= $version)" ]] ||
  fail 'The metapackage does not depend on this version of Underchat Desktop.'

export GNUPGHOME
GNUPGHOME=$(mktemp -d)
trap 'gpgconf --kill gpg-agent; rm -r -- "$GNUPGHOME"' EXIT
printf '%s\n' "$UNDERCHAT_APT_SIGNING_KEY" | gpg --batch --import
unset UNDERCHAT_APT_SIGNING_KEY

fingerprints=$(gpg --batch --with-colons --list-secret-keys |
  awk -F: '$1 == "sec" { primary = 1 } $1 == "fpr" && primary { print $10; primary = 0 }')
[[ "$fingerprints" =~ ^[A-F0-9]{40}$ ]] ||
  fail 'The secret must contain one OpenPGP primary signing key.'
fingerprint=$fingerprints
if [[ -n "${UNDERCHAT_APT_SIGNING_FINGERPRINT:-}" &&
  "$fingerprint" != "${UNDERCHAT_APT_SIGNING_FINGERPRINT^^}" ]]; then
  fail 'The signing key does not match the configured fingerprint.'
fi

repo="$site/apt"
app_pool='pool/main/u/underchat-desktop'
meta_pool='pool/main/u/underchat'
suite='dists/stable'
packages='main/binary-amd64/Packages'
install -D -m 0644 -- "$app_deb" "$repo/$app_pool/underchat-desktop_${version}_amd64.deb"
install -D -m 0644 -- "$meta_deb" "$repo/$meta_pool/underchat_${version}_amd64.deb"
mkdir -p -- "$repo/$suite/main/binary-amd64"
cd -- "$repo"

dpkg-scanpackages --arch amd64 pool /dev/null > "$suite/$packages"
gzip -n -9 -c "$suite/$packages" > "$suite/$packages.gz"

cd -- "$suite"
printf '%s\n' \
  'Origin: Underchat' \
  'Label: Underchat' \
  'Suite: stable' \
  'Codename: stable' \
  "Date: $(date -Ru)" \
  'Architectures: amd64' \
  'Components: main' \
  'Acquire-By-Hash: yes' \
  'Description: Underchat Desktop packages' > Release

for algorithm in SHA256 SHA512; do
  printf '%s:\n' "$algorithm" >> Release
  mkdir -p "main/binary-amd64/by-hash/$algorithm"
  for index in "$packages" "$packages.gz"; do
    hash=$("${algorithm,,}sum" "$index")
    hash=${hash%% *}
    printf ' %s %s %s\n' "$hash" "$(stat -c %s "$index")" "$index" >> Release
    cp -- "$index" "main/binary-amd64/by-hash/$algorithm/$hash"
  done
done

gpg --batch --local-user "$fingerprint" --digest-algo SHA512 \
  --clearsign --output InRelease Release
gpg --batch --local-user "$fingerprint" --digest-algo SHA512 \
  --armor --detach-sign --output Release.gpg Release
gpg --batch --armor --export "$fingerprint" > ../../underchat.asc
gpg --batch --dearmor --output "$GNUPGHOME/public.gpg" ../../underchat.asc
gpgv --keyring "$GNUPGHOME/public.gpg" InRelease
gpgv --keyring "$GNUPGHOME/public.gpg" Release.gpg Release
