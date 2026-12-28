class_name MenuStage
extends Node2D
# 메인 메뉴 배경 무대: 캐릭터·적 씬의 겉모습(Visual, 무기)만 복사해 세워 둔다. 몸통 로직(입력·AI·물리)은 쓰지 않는다.
# 복사한 Visual 안의 깜빡임·흔들림 스크립트는 그대로 움직이고, 숨쉬기는 여기서 준다.

@export var figures: Array[PackedScene] = []
## figures와 같은 순서. 무대(이 노드) 기준 위치.
@export var positions: Array[Vector2] = []
## figures와 같은 순서. 적 색(EnemyData.tint와 같은 역할). 없으면 흰색.
@export var tints: Array[Color] = []
@export var figure_scale: float = 2.5
## figures와 같은 순서. 없으면 figure_scale.
@export var scales: Array[float] = []
@export var breathe_amount: float = 0.04
@export var breathe_time: float = 0.9
## 무기를 든 손 각도(도). 플레이어 씬에만 무기가 있다.
@export var hand_angle_deg: float = 70.0
## false면 무기를 그리지 않는다(외형 창 미리보기: 무기가 얼굴을 가린다).
@export var show_weapon: bool = true
## 0 이상이면 세이브의 무기 강화 대신 이 레벨의 장식을 입힌다(외형 창 강화 미리보기). -1 = 세이브 값.
var preview_level: int = -1


## 값이 있으면 지금 장착한 무기·외형 대신 이것으로 입힌다(외형 창이 고르는 중인 모습을 보여 줄 때).
var weapon_override: WeaponData
var look_override: Array[LookData] = []
var use_look_override: bool = false


func _ready() -> void:
	build()


## 무대를 처음부터 다시 세운다(외형·무기를 바꾼 뒤 메인 메뉴가 부른다).
func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	build()


func build() -> void:
	for i in figures.size():
		var source: Node = figures[i].instantiate()
		_dress(source)
		_arm(source)
		var figure: Node2D = Node2D.new()
		figure.position = positions[i] if i < positions.size() else Vector2.ZERO
		figure.scale = Vector2.ONE * (scales[i] if i < scales.size() else figure_scale)
		var visual: Node2D = source.get_node("Visual").duplicate()
		visual.modulate = tints[i] if i < tints.size() else Color.WHITE
		figure.add_child(visual)
		var pivot: Node = source.get_node_or_null("WeaponPivot")
		if pivot != null and show_weapon:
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


## 플레이어 씬이면 지금 쓰는 무기의 옷·강화 장식·고른 외형을 입힌다(Visual을 복사하기 전에).
func _dress(source: Node) -> void:
	var outfit: PlayerOutfit = source.get_node_or_null("PlayerOutfit") as PlayerOutfit
	if outfit == null:
		return
	var weapon: WeaponData = _weapon()
	outfit.apply(weapon.outfit if weapon != null else null, look_override if use_look_override else RunManager.look())
	var tiers: OutfitTiers = source.get_node_or_null("OutfitTiers") as OutfitTiers
	if tiers != null and weapon != null:
		tiers.apply(preview_level if preview_level >= 0 else SaveManager.get_weapon_level(weapon), weapon.outfit)


## 무대 캐릭터가 지금 쓰는 무기를 들게 한다(모양·강화 색·빛). 칼날 재질은 씬 안 다른 캐릭터와 공유되므로 복사해서 쓴다.
func _arm(source: Node) -> void:
	var visual: WeaponVisual = source.get_node_or_null("WeaponVisual") as WeaponVisual
	var weapon: WeaponData = _weapon()
	if visual == null or weapon == null:
		return
	visual.blade.material = visual.blade.material.duplicate()
	visual.skin = LookSelect.worn_in(look_override if use_look_override else RunManager.look(), LookData.Slot.WEAPON_SKIN)
	visual.apply_shape(weapon)
	visual.apply(preview_level if preview_level >= 0 else SaveManager.get_weapon_level(weapon))


func _weapon() -> WeaponData:
	return weapon_override if weapon_override != null else RunManager.weapon()
