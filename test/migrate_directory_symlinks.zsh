#!/usr/bin/env zsh
set -euo pipefail

root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
source_dir=$root/source
home_dir=$root/home
legacy_dir=$root/legacy
mkdir -p "$source_dir/.chezmoiscripts" \
    "$source_dir/dot_weechat" "$source_dir/dot_config/rofi" \
    "$home_dir/.config" "$legacy_dir/weechat/logs" "$legacy_dir/rofi"
cp "${0:A:h}/../.chezmoiscripts/run_before_10-migrate-directory-symlinks.sh.tmpl" \
    "$source_dir/.chezmoiscripts/"
chmod 755 "$source_dir/.chezmoiscripts/run_before_10-migrate-directory-symlinks.sh.tmpl"

print -r -- 'managed configuration' > "$source_dir/dot_weechat/alias.conf"
print -r -- 'managed launcher' > "$source_dir/dot_config/rofi/config.rasi"
print -r -- 'local WeeChat history' > "$legacy_dir/weechat/logs/local.log"
print -r -- 'local Rofi state' > "$legacy_dir/rofi/local-state"
ln -s "$legacy_dir/weechat" "$home_dir/.weechat"
ln -s "$legacy_dir/rofi" "$home_dir/.config/rofi"

# Use an isolated HOME as chezmoi's template context uses it for homeDir.
HOME=$home_dir chezmoi -S "$source_dir" -D "$home_dir" apply
HOME=$home_dir chezmoi -S "$source_dir" -D "$home_dir" apply

[[ ! -L "$home_dir/.weechat" ]]
[[ ! -L "$home_dir/.config/rofi" ]]
[[ "$(<"$home_dir/.weechat/alias.conf")" == 'managed configuration' ]]
[[ "$(<"$home_dir/.config/rofi/config.rasi")" == 'managed launcher' ]]
[[ "$(<"$home_dir/.weechat/logs/local.log")" == 'local WeeChat history' ]]
[[ "$(<"$home_dir/.config/rofi/local-state")" == 'local Rofi state' ]]

print 'directory symlink migration passed'
