#!/bin/sh
# Shared by the committed source export and the release checks.
# Set version (source), arch_version (pkgver) and dist (Debian and RPM).
package_versions() {
    number='(0|[1-9][0-9]*)'
    pattern="$number[.]$number[.]$number(-(dev|(alpha|beta|rc)[.][1-9][0-9]*))?"
    if [ "$(wc -l <"$1/desktop/VERSION")" -ne 1 ] ||
       ! grep -Ex "$pattern" "$1/desktop/VERSION" | cmp -s - "$1/desktop/VERSION"; then
        echo "Expected one release such as 1.0.0-alpha.1 in desktop/VERSION" >&2
        return 1
    fi
    version=$(cat "$1/desktop/VERSION")
    for component in apps composite keyring server; do
        cmp -s "$1/desktop/VERSION" "$1/$component/VERSION" || {
            echo "$component/VERSION must match desktop/VERSION ($version)" >&2
            return 1
        }
    done
    for component in desktop composite keyring; do
        grep -Fxq "version = \"$version\"" "$1/$component/manifest.toml" || {
            echo "$component/manifest.toml must declare version $version" >&2
            return 1
        }
    done

    # Reserve alpha.0 for snapshots so they sort before the first numbered
    # alpha. A literal 'dev' would sort after both 'alpha' and 'beta'.
    case $version in
        *-dev)
            stamp=$(date -u -d "@$2" +%Y%m%d%H%M%S)
            digest=$(sha256sum "$1/REVISIONS" | cut -c1-12)
            version=${version%-dev}-alpha.0.r$stamp.g$digest ;;
    esac
    arch_version=$(printf '%s' "$version" | tr -d '-')
    dist=$(printf '%s' "$version" | tr '-' '~')
}
