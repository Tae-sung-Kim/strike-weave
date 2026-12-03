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
	print("checked ", files.size(), " bad ", bad)
	get_tree().quit(1 if bad > 0 else 0)
