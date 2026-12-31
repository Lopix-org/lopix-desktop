#!/bin/sh
# Shared by the committed source export and the release checks.
# package_versions ROOT TIME PART...   The first part names the release and the others must match.
# Set version (source), arch_version (pkgver) and dist (Debian and RPM).
package_versions() {
    versioned=$1 time=$2 lead=$3
    shift 3
    number='(0|[1-9][0-9]*)'
    pattern="$number[.]$number[.]$number(-(dev|(alpha|beta|rc)[.][1-9][0-9]*))?"
    if [ "$(wc -l <"$versioned/$lead/VERSION")" -ne 1 ] ||
       ! grep -Ex "$pattern" "$versioned/$lead/VERSION" | cmp -s - "$versioned/$lead/VERSION"; then
        echo "Expected one release such as 1.0.0-alpha.1 in $lead/VERSION" >&2
        return 1
    fi
    version=$(cat "$versioned/$lead/VERSION")
    for component in "$lead" "$@"; do
        cmp -s "$versioned/$lead/VERSION" "$versioned/$component/VERSION" || {
            echo "$component/VERSION must match $lead/VERSION ($version)" >&2
            return 1
        }
        [ ! -f "$versioned/$component/manifest.toml" ] ||
            grep -Fxq "version = \"$version\"" "$versioned/$component/manifest.toml" || {
            echo "$component/manifest.toml must declare version $version" >&2
            return 1
        }
    done

    # Reserve alpha.0 for snapshots so they sort before the first numbered
    # alpha. A literal 'dev' would sort after both 'alpha' and 'beta'.
    case $version in
        *-dev)
            stamp=$(date -u -d "@$time" +%Y%m%d%H%M%S)
            digest=$(sha256sum "$versioned/REVISIONS" | cut -c1-12)
            version=${version%-dev}-alpha.0.r$stamp.g$digest ;;
    esac
    arch_version=$(printf '%s' "$version" | tr -d '-')
    dist=$(printf '%s' "$version" | tr '-' '~')
}
