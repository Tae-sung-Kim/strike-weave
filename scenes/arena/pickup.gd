class_name Pickup
extends Area2D
# 책임: 바닥에 떨어진 아이템(스킬·룬·장신구) 하나. 둥실거리다가 플레이어가 밟거나 collect()가 불리면 loot_picked를 보내고
# 이름 글자를 띄운 뒤 사라진다. 무엇이 떨어질지는 RunManager, 놓는 건 Arena.
# shortcut: 한 판에 몇 개뿐이라 풀 없이 만들고 지운다, 드랍이 많아지면 NodePool로.

## 둥실거림 높이(px)와 한 번 오르내리는 시간(초).
@export var bob_height: float = 2.5
@export var bob_time: float = 0.6
## 주웠을 때 이름 글자가 떠오르는 거리(px)·시간(초)·크기.
@export var text_rise: float = 18.0
@export var text_time: float = 0.8
@export var text_size: int = 10
## 웨이브가 끝나 플레이어에게 빨려 갈 때 걸리는 시간(초).
@export var fly_time: float = 0.4

## 이름 글자가 그려지는 층(대미지 숫자와 같은 높이).
const TEXT_Z: int = 10

var item: Resource
var _collected: bool = false
var _bob: Tween
var _fly: Tween

@onready var visual: Node2D = $Visual
@onready var gem: Polygon2D = $Visual/Gem


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## 놓는다. 종류마다 모양이 다르다: 룬 = 길쭉한 수정, 스킬 조각 = 둥근 구슬(가운데 고리), 장신구 = 보석 박힌 반지.
## 보스 전리품(장신구·스킬)은 금빛 후광·빛기둥·반짝이가 더해진다(PickupLook).
func setup(dropped: Resource, at: Vector2) -> void:
	item = dropped
	global_position = at
	var skill: SkillData = item as SkillData
	var accessory: AccessoryData = item as AccessoryData
	if skill != null:
		gem.color = skill.color()
	elif accessory != null:
		gem.color = accessory.color
	else:
		gem.color = (item as ElementData).color
	gem.color.a = 1.0
	var kind: PickupLook.Kind = PickupLook.Kind.SKILL if skill != null else (PickupLook.Kind.ACCESSORY if accessory != null else PickupLook.Kind.RUNE)
	PickupLook.shape(gem, kind)
	if is_trophy():
		PickupLook.add_trophy_fx(visual, gem)
	_bob = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_bob.tween_property(gem, "position:y", -bob_height, bob_time / 2.0).from(0.0)
	_bob.tween_property(gem, "position:y", 0.0, bob_time / 2.0)


## 보스 전리품(보스 러시 전용 장신구·스킬 조각)인가.
func is_trophy() -> bool:
	return (item is AccessoryData and (item as AccessoryData).boss_trophy) or (item is SkillData and (item as SkillData).is_trophy())


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		collect()


## 줍는다(밟았을 때, 웨이브가 끝나 남은 것을 거둘 때). 두 번 불려도 한 번만.
func collect() -> void:
	if _collected:
		return
	_collected = true
	if _fly != null and _fly.is_valid():
		_fly.kill()
	set_deferred("monitoring", false)
	_bob.kill()
	visual.visible = false
	Events.loot_picked.emit(item)
	var label: Label = Label.new()
	label.text = _item_name()
	label.add_theme_font_size_override("font_size", text_size + (3 if is_trophy() else 0))
	label.add_theme_color_override("font_color", PickupLook.TROPHY_GOLD if is_trophy() else gem.color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	# 기둥·나무·적에 안 가리게 맨 위에.
	label.z_index = TEXT_Z
	add_child(label)
	label.position = Vector2(-label.get_combined_minimum_size().x / 2.0, -text_rise)
	if is_trophy():
		PickupLook.burst(self)
	var t: Tween = create_tween().set_parallel()
	t.tween_property(label, "position:y", -text_rise * 2.0, text_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(label, "modulate:a", 0.0, text_time).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(queue_free)


func _item_name() -> String:
	if item is SkillData:
		return tr("PICKUP_SKILL") % (item as SkillData).title()
	if item is AccessoryData:
		return tr("PICKUP_ACCESSORY") % (item as AccessoryData).label_text()
	return tr("PICKUP_RUNE") % (item as ElementData).name_text()


## 웨이브가 끝났다: delay 뒤 fly_time 동안 target(움직여도 따라감)으로 빨려 가서 줍는다. 이미 주웠으면 false.
func fly_to(target: Node2D, delay: float) -> bool:
	if _collected:
		return false
	set_deferred("monitoring", false)
	var from: Vector2 = global_position
	_fly = create_tween()
	_fly.tween_interval(delay)
	# 플레이어가 사라지면(사망 등) 그 자리에서 멈춘다.
	_fly.tween_method(func(k: float) -> void: if is_instance_valid(target): global_position = from.lerp(target.global_position, k), 0.0, 1.0, fly_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_fly.tween_callback(collect)
	return true
