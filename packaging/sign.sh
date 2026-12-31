#!/bin/sh
# Signs the Arch packages of one product and makes the index that lopix.org reads.
#   sign.sh desktop|apps|celest TAG PACKAGES OUT
# OUT gets what a GitHub release needs. The site checks the signature, the product and every
# file before it offers anything. See deploy/LOPIX.md of the server for the format.
# LOPIX_PASSPHRASE_FILE holds the passphrase where nobody can type it.
set -eu
umask 022
export LC_ALL=C
product=$1 tag=$2 packages=$(cd "$3" && pwd)
key=${LOPIX_KEY:-988C74078FD8E2F0F6A646C8742AF6C57775B9AE}
case $product in
    desktop) repo=Lopix-org/lopix-desktop ;;
    apps) repo=Lopix-org/lopix-apps ;;
    celest) repo=Lopix-org/lopix-web ;;
    *) echo "sign: no product $product" >&2; exit 2 ;;
esac
mkdir "$4"
out=$(cd "$4" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sign() {
    # shellcheck disable=SC2086 # words
    gpg --batch ${LOPIX_PASSPHRASE_FILE:+--pinentry-mode loopback --passphrase-file "$LOPIX_PASSPHRASE_FILE"} \
        --local-user "$key" --digest-algo SHA256 --no-armor --detach-sign --output "$1.sig" "$1"
}

cd "$work"
cp "$packages"/lopix*-x86_64.pkg.tar.zst .
for file in *.zst; do sign "$file"; done
repo-add -q --include-sigs "lopix-$product.db.tar.gz" ./*.zst
printf '{}' >metadata
for name in "lopix-$product.db" "lopix-$product.files"; do
    cp --remove-destination "$name.tar.gz" "$name"
    sign "$name"
    for file in "$name" "$name.sig"; do
        base64 -w0 "$file" >data
        jq -c --arg name "$file" --rawfile data data '.[$name] = $data' metadata >next
        mv next metadata
    done
done
# The names on GitHub carry the distribution, because all of them share one release.
for file in *.zst *.zst.sig; do
    jq -nc --arg name "$file" --argjson size "$(stat -c %s "$file")" --arg sum "$(sha256sum "$file" | cut -d ' ' -f 1)" \
        '{($name): {size: $size, sha256: $sum}}'
    cp "$file" "$out/arch-$(printf '%s' "$file" | sed 's/~/_tilde_/g; s/+/_plus_/g')"
done | jq -sc add >assets
jq -njc --arg product "$product" --arg repo "$repo" --arg tag "$tag" --slurpfile assets assets --slurpfile metadata metadata \
    '{product: $product, target: "arch", repo: $repo, tag: $tag, assets: $assets[0], metadata: $metadata[0]}' >index
sign index
# The signature covers these exact bytes, so nothing may format them again.
{ printf '{"index":'; cat index; printf ',"signature":"%s"}' "$(base64 -w0 index.sig)"; } >"$out/lopix-$product-arch.json"
echo "Signed $product $tag"
