#!/bin/bash
set -eu
cd "$(dirname "$0")"
src=/opt/BitChord
dst="$HOME/.local/opt/bitchord"
desktop="$HOME/.local/share/applications/bitchord.desktop"
test -x "$src/bitchord" && test -f "$src/resources/app.asar" || { echo "Install BitChord under /opt/BitChord first"; exit 1; }
mkdir -p "$dst/resources" "$(dirname "$desktop")"
for asset in "$src"/*; do
    case "$asset" in */resources|*/bitchord) continue;; esac
    ln -sfn "$asset" "$dst/"
done
install -m 644 archive.py build.py disc.py theme.css disc.css "$dst/"
install -m 755 launch "$dst/"
(cd "$dst" && python3 build.py)
if [[ -e "$desktop" ]]; then cp -n "$desktop" "$desktop.before-disc"; fi
sed "s|/usr/bin/bitchord|\"$dst/launch\"|" /usr/share/applications/bitchord.desktop > "$desktop"
