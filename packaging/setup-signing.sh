#!/bin/sh
# Once: gives the Release workflows the key that signs the packages.
#   setup-signing.sh
# Asks for the passphrase of the key, tries it, and stores key and passphrase as secrets of the
# "release" environment in every repository that releases. Only a workflow on main can use them, and
# nobody can read them back. Needs gh, logged in as an owner.
set -eu
umask 077
key=${LOPIX_KEY:-988C74078FD8E2F0F6A646C8742AF6C57775B9AE}
fail() { printf 'setup-signing: %s\n' "$1" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || fail 'log in first with: gh auth login'
[ -t 0 ] || fail 'run this in a terminal'
work=$(mktemp -d /dev/shm/lopix-key.XXXXXX)
trap 'stty echo; GNUPGHOME=$work/try gpgconf --kill all; rm -rf "$work"' EXIT
trap 'exit 130' INT TERM
printf 'Passphrase of the Lopix key (leave empty if it has none): '
stty -echo; IFS= read -r passphrase; stty echo; echo
printf '%s' "$passphrase" >"$work/passphrase"

quiet() { gpg --batch --quiet --pinentry-mode loopback --passphrase-file "$work/passphrase" "$@"; }
quiet --armor --export-secret-keys "$key" >"$work/key" && [ -s "$work/key" ] || fail 'that is not the passphrase, or the key is not on this computer'
# In a folder of its own, as the workflow does it.
mkdir "$work/try"
GNUPGHOME=$work/try quiet --import "$work/key"
echo test | GNUPGHOME=$work/try quiet --local-user "$key" --detach-sign >/dev/null || fail 'the key does not sign with this passphrase'
echo 'The key and passphrase work.'

for repo in lopix-server lopix-composite lopix-keyring lopix-desktop lopix-apps lopix-web lopix-libs; do
    gh api --silent --method PUT "repos/Lopix-org/$repo/environments/release" --input - <<'JSON'
{"deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
JSON
    gh api "repos/Lopix-org/$repo/environments/release/deployment-branch-policies" --jq '.branch_policies[].name' | grep -qx main ||
        gh api --silent --method POST "repos/Lopix-org/$repo/environments/release/deployment-branch-policies" -f name=main
    gh secret set LOPIX_SIGNING_KEY --env release --repo "Lopix-org/$repo" <"$work/key"
    # GitHub takes no empty secret. A key without a passphrase ignores this word.
    { [ -s "$work/passphrase" ] && cat "$work/passphrase" || printf none; } | gh secret set LOPIX_SIGNING_PASSPHRASE --env release --repo "Lopix-org/$repo"
done
echo 'Done. From now on GitHub can sign releases.'
