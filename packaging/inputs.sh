#!/bin/sh
# Repositories to check out for a selective export, including the recipes.
set -eu
[ "$#" -gt 0 ] || { echo 'usage: inputs.sh PRODUCT ...' >&2; exit 2; }
inputs=lopix-desktop
for product; do
    case $product in
        server|composite|libs) repos="lopix-$product" ;;
        # Both sides must agree on the library used to transfer secrets.
        desktop|keyring) repos='lopix-keyring lopix-libs' ;;
        apps) repos='lopix-apps lopix-libs' ;;
        celest) repos='lopix-web lopix-libs' ;;
        *) echo "inputs: no product $product" >&2; exit 2 ;;
    esac
    for repo in $repos; do
        case " $inputs " in *" $repo "*) ;; *) inputs="$inputs $repo" ;; esac
    done
done
printf '%s\n' "$inputs"
