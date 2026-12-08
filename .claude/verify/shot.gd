extends Node
# 실제 렌더러(Compatibility)로 실행해서
# 1) shaders/의 모든 .gdshader를 한 프레임 그려 컴파일 오류를 출력에 드러내고(헤드리스는 못 잡음),
# 2) 대상 씬을 띄워 몇 프레임 뒤 화면을 PNG로 저장한다.
# 사용: godot res://.claude/verify/shot.tscn -- [씬 경로] [저장 경로]

const WAIT_FRAMES: int = 10
const DEFAULT_OUT: String = "res://.claude/shots/shot.png"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 and args[0] != "" else str(ProjectSettings.get_setting("application/run/main_scene"))
	var out_path: String = args[1] if args.size() > 1 else DEFAULT_OUT

	for f in DirAccess.get_files_at("res://shaders"):
		if f.get_extension() == "gdshader":
			var mat: ShaderMaterial = ShaderMaterial.new()
			mat.shader = load("res://shaders".path_join(f))
			var rect: ColorRect = ColorRect.new()
			rect.size = Vector2(8, 8)
			rect.material = mat
			add_child(rect)
	await RenderingServer.frame_post_draw
	for c in get_children():
		c.queue_free()

	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		push_error("씬을 열 수 없음: " + scene_path)
		get_tree().quit(1)
		return
	var inst: Node = packed.instantiate()
	add_child(inst)
	if inst.has_method("open"):
		inst.open()
	for i in WAIT_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

	var err: Error = get_viewport().get_texture().get_image().save_png(out_path)
	if err != OK:
		push_error("스크린샷 저장 실패: " + out_path)
	else:
		print("SHOT ", ProjectSettings.globalize_path(out_path))
	get_tree().quit(0 if err == OK else 1)
