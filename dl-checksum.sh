#!/usr/bin/env sh
set -e
# current releases live on downloads.apache.org, superseded ones only on archive.apache.org
MIRRORS="https://downloads.apache.org/solr/solr https://archive.apache.org/dist/solr/solr"

TMPDIR_DL=$(mktemp -d)
trap 'rm -rf "$TMPDIR_DL"' EXIT INT TERM

# https://downloads.apache.org/solr/solr/9.1.1/solr-9.1.1.tgz.sha512
dl_ver() {
    ver=$1
    archive="solr-${ver}.tgz"
    file="${archive}.sha512"
    lsum="${TMPDIR_DL}/${file}"
    url=
    for mirror in $MIRRORS; do
        candidate="${mirror}/${ver}/${file}"
        if curl -fsSL --proto '=https' --tlsv1.2 -o "$lsum" "$candidate" 2>/dev/null; then
            url=$candidate
            break
        fi
    done
    if [ -z "$url" ]; then
        echo "no checksum file found for solr ${ver} (${file})" >&2
        exit 1
    fi
    # "<sha512> *solr-X.Y.Z.tgz": require the exact archive name
    sum=$(awk -v f="$archive" '$2 == f || $2 == "*" f {print $1}' "$lsum")
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{128}$'; then
        echo "invalid sha512 for solr ${ver} from ${url}: '${sum}'" >&2
        exit 1
    fi
    printf "  # %s\n" "$url"
    printf "  '%s': sha512:%s\n" "$ver" "$sum"
}

for v in "${@:-10.1.0}"; do
    dl_ver "$v"
done
