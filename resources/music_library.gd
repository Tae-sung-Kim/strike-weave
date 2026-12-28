class_name MusicLibrary
extends Resource
# 게임 배경 음악 목록(data/music/library.tres). 악보를 고치면 .claude/music.sh로 소리 파일을 다시 만든다.

@export var songs: Array[MusicData] = []


func of_kind(kind: MusicData.Kind) -> Array[MusicData]:
	return songs.filter(func(s: MusicData) -> bool: return s.kind == kind)
