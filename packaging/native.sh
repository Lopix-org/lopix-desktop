#!/bin/sh
# Test the unsigned candidate in a disposable target container. The exception
# for unsigned files is local to the generated file:// repository.
#   native.sh TARGET PACKAGES PRODUCT
#   native.sh names TARGET PRODUCT       expected packages for the target
#   native.sh needs TARGET PRODUCT       required sibling products
set -eu
export LC_ALL=C

fail() { echo "native: $*" >&2; exit 1; }

names() {
    case $2 in
        desktop)
            echo lopix lopix-desktop
            [ "$1" = ubuntu2404 ] || echo lopix-keyring-desktop ;;
        keyring)
            [ "$1" != ubuntu2404 ] || fail "Keyring requires newer OpenSSL on $1"
            echo lopix-keyring
            case $1 in arch|debian13) echo lopix-keyring-login ;; esac ;;
        apps) echo lopix-apps lopix-larp lopix-explorer lopix-lopad lopix-crisp lopix-helix lopix-taskmanager ;;
        celest|server|composite|libs) echo "lopix-$2" ;;
        *) fail "unknown product $2" ;;
    esac
}
needs() {
    case $2 in
        desktop)
            echo server composite apps
            [ "$1" = ubuntu2404 ] || echo keyring ;;
        keyring) case $1 in arch|debian13) echo desktop ;; esac ;;
    esac
}
case $1 in
    names) names "$2" "$3"; exit ;;
    needs) needs "$2" "$3"; exit ;;
esac

target=$1 directory=$2 product=$3
packages=$(names "$target" "$product")
required=$(needs "$target" "$product")
work=$(mktemp -d)
chmod 755 "$work"
cp "$directory"/* "$work/"
cd "$work"
site=https://lopix.org/repo
previous=
case $target in
    arch) family=arch config=arch/lopix.conf ;;
    debian13) family=apt config=debian/trixie.sources ;;
    ubuntu2404) family=apt config=ubuntu/noble.sources ;;
    ubuntu2604) family=apt config=ubuntu/resolute.sources ;;
    fedora*) family=rpm config=fedora/${target#fedora}/lopix.repo ;;
    openmandriva-*) family=rpm config=openmandriva/${target#openmandriva-}/lopix.repo ;;
    *) fail "unknown target $target" ;;
esac

# Compare the entire expected package set and the installed versions. A
# resolver that silently kept a public copy of an older version must fail.
versions() {
    case $family:$1 in
        arch:files) pacman -Qp ./*.pkg.tar.zst ;;
        arch:installed) pacman -Q $packages ;;
        apt:files)
            for file in ./*.deb; do
                name=$(dpkg-deb -f "$file" Package)
                version=$(dpkg-deb -f "$file" Version)
                echo "$name $version"
            done ;;
        apt:installed) dpkg-query -W -f='${Package} ${Version}\n' $packages ;;
        rpm:files) rpm -qp --queryformat '%{NAME} %{VERSION}-%{RELEASE}\n' ./*.rpm ;;
        rpm:installed) rpm -q --queryformat '%{NAME} %{VERSION}-%{RELEASE}\n' $packages ;;
    esac
}

versions files >built
printf '%s\n' $packages | sort >expected
cut -d' ' -f1 built | sort >actual
[ "$(cat actual)" = "$(cat expected)" ] || fail "unexpected packages for $product on $target: $(cat actual)"
sort -o built built

case $family in
    arch) pacman -S --needed --noconfirm curl jq ;;
    apt) apt-get install -qy --no-install-recommends curl ca-certificates jq gpg dpkg-dev ;;
    rpm) dnf install -y jq gnupg2 createrepo_c
         command -v curl >/dev/null || dnf install -y curl ;;
esac

fetch() { curl -fsSL --retry 3 "$site/$1" -o "$2"; }
# Only CI requests an upgrade from the version currently offered. A missing
# sibling dependency is always an error, even for a first release.
if [ -n "$required" ] || [ "${LOPIX_UPGRADE:-0}" = 1 ]; then
    code=$(curl -sSL --retry 3 "$site/" -o status -w '%{http_code}')
    case $code in
        200) jq -e '.targets | type == "object"' status >/dev/null ;;
        404) echo '{"targets":{}}' >status ;; # first release
        *) fail "public repository lookup returned HTTP $code" ;;
    esac
    jq -e --arg t "$target" '.targets[$t].products // {}' status >products
    for sibling in $required; do
        jq -e --arg p "$sibling" '.[$p] | type == "string" and length > 0' products >/dev/null ||
            fail "no $sibling for $target, needed by $product"
    done
    if [ "${LOPIX_UPGRADE:-0}" = 1 ]; then
        previous=$(jq -r --arg p "$product" '.[$p] // empty' products)
        if [ "$previous" = "v${LOPIX_VERSION:-}" ]; then previous=; fi
    fi
fi

pacman_conf=/etc/pacman.conf
if [ -n "$previous$required" ]; then
    fingerprint=988C74078FD8E2F0F6A646C8742AF6C57775B9AE
    # Without a line break at its end, as the website has it, rpm 6.1 does not read a key. The installer writes one, too.
    if [ "$family" = rpm ]; then fetch gpg.key key; echo >>key; else fetch lopix.gpg key; fi
    gpg --batch --with-colons --show-keys key >keys
    [ "$(awk -F: '/^pub:/ {primary=1} /^fpr:/ && primary {print $10; primary=0}' keys)" = "$fingerprint" ] ||
        fail "wrong public repository signing key"
    case $family in
        arch)
            pacman-key --add key
            pacman-key --lsign-key "$fingerprint"
            fetch "$config" public.conf
            pacman_conf=$work/public.conf
            pacman --config "$pacman_conf" -Sy --noconfirm ;;
        apt)
            install -Dm644 key /etc/apt/keyrings/lopix.gpg
            fetch "$config" /etc/apt/sources.list.d/lopix.sources
            apt-get update -q -o APT::Update::Error-Mode=any ;;
        rpm)
            install -Dm644 key /etc/pki/rpm-gpg/RPM-GPG-KEY-lopix
            fetch "$config" /etc/yum.repos.d/lopix.repo ;;
    esac
fi

if [ -n "$previous" ]; then
    echo "Testing upgrade from $previous on $target"
    case $family in
        arch) pacman --config "$pacman_conf" -S --noconfirm $packages ;;
        apt) apt-get install -qy --no-install-recommends $packages ;;
        rpm) dnf install -y --setopt=install_weak_deps=False $packages ;;
    esac
fi

case $family in
    arch)
        repo-add -q candidate.db.tar.gz ./*.pkg.tar.zst
        cp "$pacman_conf" candidate.conf
        printf '\n[candidate]\nSigLevel = Never\nServer = file://%s\n' "$work" >>candidate.conf
        pacman --config candidate.conf -Sy --noconfirm ;;
    apt)
        dpkg-scanpackages . /dev/null >Packages
        printf 'deb [trusted=yes] file:%s ./\n' "$work" >/etc/apt/sources.list.d/00candidate.list
        apt-get update -q -o APT::Update::Error-Mode=any ;;
    rpm) createrepo_c --quiet . ;;
esac

candidate() {
    case $family in
        arch)
            set --
            for name in $packages; do set -- "$@" "candidate/$name"; done
            pacman --config candidate.conf -S --noconfirm "$@" ;;
        apt)
            apt-get install -qy --no-install-recommends $packages ;;
        rpm)
            # With the version: told only the name, dnf leaves an older package as it is.
            dnf --repofrompath="candidate,file://$work" --setopt=candidate.gpgcheck=0 \
                --setopt=candidate.priority=1 --setopt=install_weak_deps=False install -y $(sed 's/ /-/' built) ;;
    esac
    versions installed >installed
    sort -o installed installed
    [ "$(cat installed)" = "$(cat built)" ] || fail "installed versions differ from candidate on $target"
}
candidate
case $family in
    arch) pacman -Rc --noconfirm $packages ;;
    apt) apt-get purge -qy $packages ;;
    rpm) dnf remove -y $packages ;;
esac
# Install from scratch after removal, leaving the packages in place for ldd
# and the library consumer check.
candidate
case $family in
    arch) pacman -Qlq $packages ;;
    apt) dpkg -L $packages ;;
    rpm) rpm -ql $packages ;;
esac >/tmp/files
