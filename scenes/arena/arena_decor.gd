class_name ArenaDecor
extends Node2D
# 책임: 아레나 장식(모서리 기둥, 위 벽 횃불) 배치와 바닥 셰이더에 횃불 위치 넘기기. 판정 없음(충돌체 없음).

## 바닥(arena_floor 셰이더 재질). 횃불 자리에 따뜻한 빛을 그리게 위치를 넣어 준다.
@export var floor_rect: CanvasItem
@export var torch_scene: PackedScene
## 횃불 위치(월드). 바닥 셰이더는 8개까지. HUD 패널(왼쪽 위 체력, 가운데 위 웨이브, 아래 스킬 칸)에 가리지 않는 자리.
@export var torch_positions: PackedVector2Array = PackedVector2Array([Vector2(208, 12), Vector2(432, 12), Vector2(12, 180), Vector2(628, 180), Vector2(100, 348), Vector2(540, 348)])
## 기둥 위치(월드, 가운데)와 크기, 색(윗면, 옆면, 그림자).
@export var pillar_positions: PackedVector2Array = PackedVector2Array([Vector2(16, 16), Vector2(624, 16), Vector2(16, 344), Vector2(624, 344)])
@export var pillar_size: Vector2 = Vector2(22, 22)
@export var pillar_height: float = 6.0
@export var pillar_top: Color = Color(0.42, 0.4, 0.46)
@export var pillar_side: Color = Color(0.24, 0.23, 0.28)
@export var pillar_shadow: Color = Color(0, 0, 0, 0.3)


func _ready() -> void:
	for p in torch_positions:
		var torch: Node2D = torch_scene.instantiate()
		torch.position = p
		add_child(torch)
	var mat: ShaderMaterial = floor_rect.material as ShaderMaterial
	if mat != null:
		var lights: PackedVector2Array = torch_positions.slice(0, 8)
		mat.set_shader_parameter("lights", lights)
		mat.set_shader_parameter("light_count", lights.size())


## 기둥: 그림자(오른쪽 아래) → 옆면(아래쪽 두께) → 윗면.
func _draw() -> void:
	for p in pillar_positions:
		var top: Rect2 = Rect2(p - pillar_size / 2.0 - Vector2(0, pillar_height), pillar_size)
		draw_rect(Rect2(top.position + Vector2(3, pillar_height + 3), pillar_size), pillar_shadow)
		draw_rect(Rect2(top.position + Vector2(0, pillar_height), pillar_size), pillar_side)
		draw_rect(top, pillar_top)
		draw_rect(top, pillar_side.darkened(0.3), false, 1.0)
