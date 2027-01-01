#!/bin/sh
# Signs the packages of one product and makes the indexes that lopix.org reads.
#   sign.sh PRODUCT TAG PACKAGES OUT
# PACKAGES has a folder for each distribution, named like the targets of packaging/build.sh. OUT gets
# what a GitHub release needs. The site checks the signature, the product and every file before it
# offers anything. See deploy/LOPIX.md of the server for the format.
# Runs on Debian 13 with apt-utils, createrepo-c, gpg, jq, libarchive-tools, makepkg, pacman-package-manager and rpm.
# LOPIX_PASSPHRASE_FILE holds the passphrase where nobody can type it.
set -eu
umask 022
export LC_ALL=C
product=$1 tag=$2 packages=$(cd "$3" && pwd)
key=${LOPIX_KEY:-988C74078FD8E2F0F6A646C8742AF6C57775B9AE}
case $product in
    server | composite | keyring | desktop | apps | libs) repo=Lopix-org/lopix-$product ;;
    celest) repo=Lopix-org/lopix-web ;;
    *) echo "sign: no product $product" >&2; exit 2 ;;
esac
mkdir "$4"
out=$(cd "$4" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unlock=${LOPIX_PASSPHRASE_FILE:+--pinentry-mode loopback --passphrase-file $LOPIX_PASSPHRASE_FILE}
sign() { # FILE SIGNATURE HOW...
    file=$1 signature=$2; shift 2
    # shellcheck disable=SC2086 # words
    gpg --batch --yes $unlock --local-user "$key" --digest-algo SHA256 --output "$signature" "$@" "$file"
}

# Each of these works in a folder of its own. They leave the packages in $pool, their names in the
# file packages, and the names of the files that the site itself serves in the file served.
arch() {
    pool=.
    cp "$from"/lopix*-x86_64.pkg.tar.zst .
    for file in *.zst; do sign "$file" "$file.sig" --no-armor --detach-sign; done
    repo-add -q --include-sigs "lopix-$product.db.tar.gz" ./*.zst
    for name in "lopix-$product.db" "lopix-$product.files"; do
        cp --remove-destination "$name.tar.gz" "$name"
        sign "$name" "$name.sig" --no-armor --detach-sign
        printf '%s\n' "$name" "$name.sig" >>served
    done
    ls -- *.zst *.zst.sig >packages
}
apt() {
    case $target in
        debian13) suite=trixie ;;
        ubuntu2404) suite=noble ;;
        ubuntu2604) suite=resolute ;;
    esac
    pool=pool/$suite dist=dists/$suite
    mkdir -p "$pool" "$dist/main/binary-amd64"
    cp "$from"/lopix*_amd64.deb "$pool/"
    index=$dist/main/binary-amd64/Packages
    apt-ftparchive packages "$pool" >"$index"
    gzip -n9k "$index"
    set --
    for setting in Origin=Lopix Label=Lopix "Suite=$suite" "Codename=$suite" Components=main Architectures=amd64 Acquire-By-Hash=yes; do
        set -- "$@" -o "APT::FTPArchive::Release::$setting"
    done
    apt-ftparchive --no-md5 --no-sha1 --no-sha512 "$@" release "$dist" >release
    mv release "$dist/Release"
    sign "$dist/Release" "$dist/Release.gpg" --armor --detach-sign
    sign "$dist/Release" "$dist/InRelease" --clearsign
    printf '%s\n' "$index" "$index.gz" "$dist/Release" "$dist/Release.gpg" "$dist/InRelease" >served
    (cd "$pool" && ls) >packages
    # It leaves out what it cannot read, and only warns.
    [ "$(grep -c '^Filename: ' "$index")" = "$(wc -l <packages)" ]
}
rpms() {
    pool=Packages
    mkdir "$pool" rpmdb
    cp "$from"/lopix*.x86_64.rpm "$pool/"
    gpg --batch --armor --export "$key" >key.asc
    rpmkeys --dbpath "$PWD/rpmdb" --import key.asc
    rpmsign --dbpath "$PWD/rpmdb" --define "_gpg_name $key" --define "_gpg_sign_cmd_extra_args $unlock" --resign "$pool"/*.rpm >/dev/null
    rpmkeys --dbpath "$PWD/rpmdb" --define '_pkgverify_level all' --checksig "$pool"/*.rpm
    createrepo_c --quiet --no-database --checksum sha256 --general-compress-type gz .
    sign repodata/repomd.xml repodata/repomd.xml.asc --armor --detach-sign
    ls repodata/* >served
    (cd "$pool" && ls) >packages
}

for from in "$packages"/*/; do
    from=${from%/} target=${from##*/}
    mkdir "$work/$target"
    cd "$work/$target"
    case $target in
        arch) arch ;;
        debian* | ubuntu*) apt ;;
        fedora* | openmandriva*) rpms ;;
        *) echo "sign: no target $target" >&2; exit 2 ;;
    esac
    printf '{}' >metadata
    while read -r name; do
        base64 -w0 "$name" >data
        jq -c --arg name "$name" --rawfile data data '.[$name] = $data' metadata >next
        mv next metadata
    done <served
    # The names on GitHub carry the distribution, because all of them share one release.
    while read -r file; do
        jq -nc --arg name "$file" --argjson size "$(stat -c %s "$pool/$file")" --arg sum "$(sha256sum "$pool/$file" | cut -d ' ' -f 1)" \
            '{($name): {size: $size, sha256: $sum}}'
        cp "$pool/$file" "$out/$target-$(printf '%s' "$file" | sed 's/~/_tilde_/g; s/+/_plus_/g')"
    done <packages | jq -sc add >assets
    jq -njc --arg product "$product" --arg target "$target" --arg repo "$repo" --arg tag "$tag" --slurpfile assets assets --slurpfile metadata metadata \
        '{product: $product, target: $target, repo: $repo, tag: $tag, assets: $assets[0], metadata: $metadata[0]}' >index
    sign index index.sig --no-armor --detach-sign
    # The signature covers these exact bytes, so nothing may format them again.
    { printf '{"index":'; cat index; printf ',"signature":"%s"}' "$(base64 -w0 index.sig)"; } >"$out/lopix-$product-$target.json"
    cd "$work"
    rm -rf "${work:?}/$target"
    echo "Signed $product $tag for $target"
done
