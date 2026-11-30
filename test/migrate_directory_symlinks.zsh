#!/usr/bin/env zsh
set -euo pipefail

repo=${0:A:h:h}
# Last integrated master with the legacy installer and directory layout.
legacy_commit=6656c34991cc5427d8fed09567db58101e9c9a71
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
source_dir=$root/source
home_dir=$root/home
export HOME=$home_dir DOTFILES_CONTAINER=1 GIT_LFS_SKIP_SMUDGE=1

git clone --quiet --shared --no-checkout "$repo" "$source_dir"
git -C "$source_dir" checkout --quiet --detach "$legacy_commit"
mkdir -p "$home_dir/.config" "$home_dir/.tmux/plugins/tpm" \
    "$source_dir/config/weechat/logs"
print -r -- 'local WeeChat history' > "$source_dir/config/weechat/logs/local.log"
ln -s "$source_dir/config/weechat/" "$home_dir/.weechat"
ln -s "$source_dir/config/rofi/" "$home_dir/.config/rofi"
[[ -d "$home_dir/.weechat" && -d "$home_dir/.config/rofi" ]]

git -C "$source_dir" checkout --quiet --detach "$(git -C "$repo" rev-parse HEAD)"
# Exercise edits to the hook from the working tree during local development.
cp "$repo/.chezmoiscripts/run_before_10-migrate-directory-symlinks.sh.tmpl" \
    "$source_dir/.chezmoiscripts/"
[[ -L "$home_dir/.config/rofi" && ! -e "$home_dir/.config/rofi" ]]
[[ -d "$home_dir/.weechat" ]]

for attempt in 1 2; do
    chezmoi -S "$source_dir" -D "$home_dir" apply
    chezmoi -S "$source_dir" -D "$home_dir" verify --exclude=scripts
    [[ -d "$home_dir/.weechat" && ! -L "$home_dir/.weechat" ]]
    [[ -d "$home_dir/.config/rofi" && ! -L "$home_dir/.config/rofi" ]]
    cmp "$source_dir/dot_config/rofi/config.rasi" "$home_dir/.config/rofi/config.rasi"
    cmp "$source_dir/dot_weechat/alias.conf" "$home_dir/.weechat/alias.conf"
    [[ "$(<"$home_dir/.weechat/logs/local.log")" == 'local WeeChat history' ]]
    [[ "$(<"$source_dir/config/weechat/logs/local.log")" == 'local WeeChat history' ]]
done

print 'legacy checkout upgrade and repeat apply passed'
