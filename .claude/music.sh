#!/bin/sh
# 배경 음악 소리 파일을 다시 만든다: .claude/music.sh [곡 id ...] (안 쓰면 전부). 네 곡씩 동시에 만든다.
cd "$(dirname "$0")/.." || exit 1
mkdir -p assets/audio/music
[ $# -eq 0 ] && set -- $(sed -n 's/^id = &"\(.*\)"$/\1/p' data/music/library.tres)
n=0
for id in "$@"; do
	godot --headless -s .claude/make_music.gd -- "$id" 2>&1 | grep -vE "^Godot Engine|^\s*$" &
	n=$((n + 1))
	[ $((n % 4)) -eq 0 ] && wait
done
wait
# 되풀이(Forward)와 QOA 압축으로 가져온다. 새 곡은 .import가 먼저 생겨야 해서 두 번 돈다.
godot --headless --import >/dev/null 2>&1
sed -i.bak 's/^edit\/loop_mode=.*/edit\/loop_mode=2/; s/^compress\/mode=.*/compress\/mode=2/' assets/audio/music/*.import && rm -f assets/audio/music/*.import.bak
godot --headless --import >/dev/null 2>&1
