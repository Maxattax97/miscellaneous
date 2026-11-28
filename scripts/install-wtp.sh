#!/usr/bin/env bash
set -eu

# Official releases: https://github.com/satococoa/wtp/releases
version=2.11.1
bin_dir="$HOME/.local/bin"
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

install_binary() {
    local platform archive url expected actual

    case "$(uname -s)-$(uname -m)" in
        Linux-x86_64) platform=Linux_x86_64 ;;
        Linux-aarch64 | Linux-arm64) platform=Linux_arm64 ;;
        Darwin-arm64) platform=Darwin_arm64 ;;
        *)
            echo "wtp: no release binary for $(uname -s)-$(uname -m)" >&2
            return 1
            ;;
    esac

    archive="wtp_${version}_${platform}.tar.gz"
    url="https://github.com/satococoa/wtp/releases/download/v${version}"

    curl -fsSL "$url/$archive" -o "$tmpdir/$archive" || return 1
    curl -fsSL "$url/checksums.txt" -o "$tmpdir/checksums.txt" || return 1

    expected=$(awk -v file="$archive" '$2 == file { print $1 }' "$tmpdir/checksums.txt") || return 1
    if [ -z "$expected" ]; then
        echo "wtp: release checksum not found" >&2
        return 1
    fi

    if command -v sha256sum > /dev/null 2>&1; then
        actual=$(sha256sum "$tmpdir/$archive") || return 1
    elif command -v shasum > /dev/null 2>&1; then
        actual=$(shasum -a 256 "$tmpdir/$archive") || return 1
    else
        echo "wtp: no SHA-256 checksum utility available" >&2
        return 1
    fi

    if [ "${actual%% *}" != "$expected" ]; then
        echo "wtp: checksum mismatch" >&2
        return 1
    fi

    tar -xzf "$tmpdir/$archive" -C "$tmpdir" wtp || return 1
    install -m 755 "$tmpdir/wtp" "$bin_dir/wtp" || return 1
}

mkdir -p "$bin_dir"

if install_binary; then
    echo "Installed wtp from the verified release archive."
elif command -v go > /dev/null 2>&1; then
    echo "wtp: binary installation failed; trying Go installation." >&2
    GOBIN="$bin_dir" go install "github.com/satococoa/wtp/v2/cmd/wtp@v${version}"
else
    echo "wtp: binary installation failed and Go is not available." >&2
    exit 1
fi

"$bin_dir/wtp" --version
