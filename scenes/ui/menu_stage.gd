extends Node2D
# 메인 메뉴 배경 무대: 캐릭터·적 씬의 겉모습(Visual, 무기)만 복사해 세워 둔다. 몸통 로직(입력·AI·물리)은 쓰지 않는다.
# 복사한 Visual 안의 깜빡임·흔들림 스크립트는 그대로 움직이고, 숨쉬기는 여기서 준다.

@export var figures: Array[PackedScene] = []
## figures와 같은 순서. 무대(이 노드) 기준 위치.
@export var positions: Array[Vector2] = []
## figures와 같은 순서. 적 색(EnemyData.tint와 같은 역할). 없으면 흰색.
@export var tints: Array[Color] = []
@export var figure_scale: float = 2.5
@export var breathe_amount: float = 0.04
@export var breathe_time: float = 0.9
## 무기를 든 손 각도(도). 플레이어 씬에만 무기가 있다.
@export var hand_angle_deg: float = 70.0


func _ready() -> void:
	for i in figures.size():
		var source: Node = figures[i].instantiate()
		var figure: Node2D = Node2D.new()
		figure.position = positions[i] if i < positions.size() else Vector2.ZERO
		figure.scale = Vector2.ONE * figure_scale
		var visual: Node2D = source.get_node("Visual").duplicate()
		visual.modulate = tints[i] if i < tints.size() else Color.WHITE
		figure.add_child(visual)
		var pivot: Node = source.get_node_or_null("WeaponPivot")
		if pivot != null:
			var weapon: Node2D = pivot.duplicate()
			weapon.get_node("AimLine").queue_free()
			weapon.get_node("Hand").rotation = deg_to_rad(hand_angle_deg)
			figure.add_child(weapon)
		source.free()
		add_child(figure)
		_breathe(visual, randf() * breathe_time)


func _breathe(visual: Node2D, delay: float) -> void:
	var tween: Tween = visual.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_interval(delay)
	tween.tween_property(visual, "scale", Vector2(1.0 + breathe_amount, 1.0 - breathe_amount), breathe_time)
	tween.tween_property(visual, "scale", Vector2.ONE, breathe_time)
