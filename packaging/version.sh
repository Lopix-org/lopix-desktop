#!/bin/sh
# Shared by the committed source export and the release checks.
# package_versions ROOT TIME PART   Sets version (source), arch_version (pkgver) and
# dist (Debian and RPM) from the VERSION of a part.
package_versions() {
    versioned=$1/$3 time=$2
    number='(0|[1-9][0-9]*)'
    pattern="$number[.]$number[.]$number(-(dev|(alpha|beta|rc)[.][1-9][0-9]*))?"
    if [ "$(wc -l <"$versioned/VERSION")" -ne 1 ] ||
       ! grep -Ex "$pattern" "$versioned/VERSION" | cmp -s - "$versioned/VERSION"; then
        echo "Expected one release such as 1.0.0-alpha.1 in $3/VERSION" >&2
        return 1
    fi
    version=$(cat "$versioned/VERSION")
    [ ! -f "$versioned/manifest.toml" ] ||
        grep -Fxq "version = \"$version\"" "$versioned/manifest.toml" || {
        echo "$3/manifest.toml must declare version $version" >&2
        return 1
    }

    # Reserve alpha.0 for snapshots so they sort before the first numbered
    # alpha. A literal 'dev' would sort after both 'alpha' and 'beta'.
    case $version in
        *-dev)
            stamp=$(date -u -d "@$time" +%Y%m%d%H%M%S)
            digest=$(sha256sum "$1/REVISIONS" | cut -c1-12)
            version=${version%-dev}-alpha.0.r$stamp.g$digest ;;
    esac
    arch_version=$(printf '%s' "$version" | tr -d '-')
    dist=$(printf '%s' "$version" | tr '-' '~')
}
