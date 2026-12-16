extends Node
# 모든 .gd/.tscn/.tres를 load()해서 실패한 파일을 보고한다. 씬으로 실행하므로 autoload(Events 등)가 등록된 상태다.

func _collect(dir: String, out: Array[String]) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d != "addons":
			_collect(dir.path_join(d), out)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "tscn", "tres"]:
			out.append(dir.path_join(f))


func _ready() -> void:
	var files: Array[String] = []
	_collect("res://", files)
	var bad: int = 0
	for f in files:
		if load(f) == null:
			print("LOAD FAIL: ", f)
			bad += 1
	bad += _check_duplicates(files)
	print("checked ", files.size(), " bad ", bad)
	get_tree().quit(1 if bad > 0 else 0)


## 복사해 만든 리소스가 원본과 같은 uid를 쓰거나, 한 파일 안에서 ext_resource id가 겹치면 Godot는 조용히 넘어가서 엉뚱한 것을 읽는다. 그 경우를 오류로 센다.
func _check_duplicates(files: Array[String]) -> int:
	var bad: int = 0
	var uids: Dictionary = {}
	var uid_re: RegEx = RegEx.create_from_string("^\\[gd_(?:resource|scene)[^\\]]*uid=\"(uid://[a-z0-9]+)\"")
	var id_re: RegEx = RegEx.create_from_string("^\\[(?:ext|sub)_resource[^\\]]* id=\"([^\"]+)\"")
	for f in files:
		if f.get_extension() == "gd":
			continue
		var seen: Dictionary = {}
		var first: bool = true
		for line in FileAccess.get_file_as_string(f).split("\n"):
			if first:
				first = false
				var m: RegExMatch = uid_re.search(line)
				if m != null:
					if uids.has(m.get_string(1)):
						print("DUP UID: ", f, " = ", uids[m.get_string(1)])
						bad += 1
					else:
						uids[m.get_string(1)] = f
			var im: RegExMatch = id_re.search(line)
			if im != null:
				var key: String = line.substr(1, 12) + im.get_string(1)
				if seen.has(key):
					print("DUP RESOURCE ID: ", f, " ", im.get_string(1))
					bad += 1
				seen[key] = true
	return bad
