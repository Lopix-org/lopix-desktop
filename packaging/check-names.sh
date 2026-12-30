#!/bin/sh
# Compares packaging/DISTRIBUTION/depends.tsv with the public package lists of
# the distribution: each name must exist and contain what the table says.
#   check-names.sh FOLDER [arch|debian|ubuntu|fedora ...]
# The lists (150 MB together) are kept in FOLDER. Without a depends.tsv it only
# makes FOLDER/NAME.index with lines "library-or-program package" and "= package".
# ubuntu uses the table of debian. RELEASES may be changed here.
set -eu
DEBIAN=${DEBIAN:-trixie} UBUNTU=${UBUNTU:-resolute} FEDORA=${FEDORA:-44}
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1"; cd "$1"; shift
[ $# -gt 0 ] || set -- arch debian ubuntu fedora
get() { [ -s "$2" ] || { curl -fsSL "$1" -o "$2.part" && mv "$2.part" "$2"; }; }
# "path package[,package]" to "library-or-program package"
wanted() { awk 'NF < 2 { next } { m = split($NF, q, ",")
    for (i = 1; i <= m; i++) { k = split(q[i], s, "/"); if (s[k] != "" && !(s[k] in seen)) { seen[s[k]]; print "=", s[k] } }
    n = split($1, p, "/"); f = p[n]
    if ($1 ~ /^(usr\/)?s?bin\/[^\/]+$/ || ($1 ~ /^(usr\/)?lib(64|\/x86_64-linux-gnu)?\/[^\/]*$/ && f ~ /^lib.*\.so\.[0-9]+$/)) {
        for (i = 1; i <= m; i++) { k = split(q[i], s, "/"); print f, s[k] } } }'; }
deb() { get "$1/$2" "$3.gz"; gzip -dc "$3.gz" | wanted; }
index() {
    case $1 in
    arch) for r in core extra; do
            get "https://geo.mirror.pkgbuild.com/$r/os/x86_64/$r.files.tar.gz" "arch-$r.tar.gz"
            bsdtar -xOf "arch-$r.tar.gz" '*/desc' '*/files'
        done | awk '/^%/ { part = $0; next } part == "%NAME%" && NF { name = $1 } part == "%FILES%" && NF { print $1, name }' | wanted ;;
    debian) for a in amd64 all; do
            deb "https://deb.debian.org/debian/dists/$DEBIAN/main" "Contents-$a.gz" "debian-$DEBIAN-$a"
        done ;;
    ubuntu) deb "https://archive.ubuntu.com/ubuntu/dists/$UBUNTU" Contents-amd64.gz "ubuntu-$UBUNTU" ;;
    fedora) base=https://dl.fedoraproject.org/pub/fedora/linux/releases/$FEDORA/Everything/x86_64/os
        get "$base/repodata/repomd.xml" "fedora-$FEDORA.xml"
        get "$base/$(grep -o 'repodata/[^"]*-primary\.xml\.[a-z]*' "fedora-$FEDORA.xml" | head -n 1)" "fedora-$FEDORA.list"
        bsdcat "fedora-$FEDORA.list" | awk '
            /<name>/ { gsub(/<[^>]*>|^ */, ""); name = $0; print "=", name }
            /<rpm:provides>/ { on = 1 } /<\/rpm:provides>/ { on = 0 }
            on && /\.so\.[0-9]+\(\)\(64bit\)"/ { match($0, /name="[^(]*/); print substr($0, RSTART + 6, RLENGTH - 6), name }
            /<file>\/usr\/s?bin\// { gsub(/<[^>]*>|^ */, ""); n = split($0, p, "/"); print p[n], name }' ;;
    esac | sort -u
}
file_for() {
    case $1 in
        fedora) echo "fedora-$FEDORA.index" ;;
        *) echo "$1.index" ;;
    esac
}
for d; do
    file=$(file_for "$d")
    [ -s "$file" ] || { index "$d" >"$file.new" && mv "$file.new" "$file"; } &
done
wait
bad=0
for d; do
    table=$here/$d/depends.tsv
    [ "$d" != ubuntu ] || table=$here/debian/depends.tsv
    [ -f "$table" ] || continue
    awk -F '\t' -v d="$d" -v fedora="$FEDORA" '
        NR == FNR { split($0, a, " "); has[a[1], a[2]] = 1; next }
        /^#/ || !NF { next }
        d == "ubuntu" && $1 == "lopix-keyring-login" { next }
        { n = split($3, name, / *\| */); m = split($4, item, " ")
          for (i = 1; i <= m; i++) { if (item[i] == "-") item[i] = "="
            if (d == "fedora" && fedora == 45) {
                # Fedora 45 also moved the optional media libraries to FFmpeg 9.
                if (item[i] == "libcrypto.so.3") item[i] = "libcrypto.so.4"
                else if (item[i] == "libavutil.so.60") item[i] = "libavutil.so.61"
                else if (item[i] == "libavcodec.so.62") item[i] = "libavcodec.so.63"
                else if (item[i] == "libavformat.so.62") item[i] = "libavformat.so.63"
                else if (item[i] == "libswresample.so.6") item[i] = "libswresample.so.7"
                else if (item[i] == "libswscale.so.9") item[i] = "libswscale.so.10"
            }
            ok = 0; for (k = 1; k <= n; k++) if ((item[i], name[k]) in has) ok = 1
            if (!ok) { print d ": " (item[i] == "=" ? "there is no " : item[i] " is not in ") $3; bad = 1 } else good++ } }
        END { print d ": " good + 0 " names, libraries and programs found"; exit bad }' "$(file_for "$d")" "$table" || bad=1
done
exit $bad
