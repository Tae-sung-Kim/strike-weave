class_name EnemySlam
extends Node2D
# 책임: 기둥·나무·벽에 세게 부딪힌 적의 추가 대미지와 기절(머리 위 별), 금 간 기둥 부수기. 수치는 HazardData.
# Enemy가 만들어 붙이고 매 물리 프레임 이동 뒤 check를 부른다. 보스는 금 간 기둥만 부수고 자신은 멀쩡하다.

const DATA: HazardData = preload("res://data/hazards/default.tres")
## 벽(4)과 장애물(32) 충돌 레이어.
const SOLID_MASK: int = 36

## 기절 별: 개수, 도는 속도(라디안/초), 도는 타원 크기와 머리 위 높이(px), 색.
@export var star_count: int = 3
@export var star_speed: float = 6.0
@export var star_orbit: Vector2 = Vector2(8, 3)
@export var star_height: float = 15.0
@export var star_color: Color = Color(1, 0.9, 0.35)

var _cooldown: float = 0.0
var _stun_left: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	reset()


func reset() -> void:
	_cooldown = 0.0
	_stun_left = 0.0
	hide()


## 이번 프레임에 부딪혔는지 보고 처리한다. knockback = 밀리는 속도, dash = 돌진 속도(돌진이 아니면 0).
func check(enemy: Enemy, knockback: Vector2, dash: Vector2, delta: float) -> void:
	_tick(delta)
	if _cooldown > 0.0 or (knockback == Vector2.ZERO and dash == Vector2.ZERO):
		return
	for i in enemy.get_slide_collision_count():
		var hit: KinematicCollision2D = enemy.get_slide_collision(i)
		var solid: StaticBody2D = hit.get_collider() as StaticBody2D
		if solid == null or solid.collision_layer & SOLID_MASK == 0:
			continue
		var dashed: bool = impact_speed(dash, hit.get_normal()) >= DATA.slam_min_speed
		if not dashed and impact_speed(knockback, hit.get_normal()) < DATA.slam_min_speed:
			continue
		_cooldown = DATA.slam_cooldown
		var pillar: Pillar = solid as Pillar
		if pillar != null and pillar.shatter() and enemy.effects != null and enemy.death_effect != null:
			enemy.effects.play(enemy.death_effect, pillar.global_position, Vector2.ZERO, pillar.rim_color)
		if not enemy.data.is_boss:
			_stun_left = DATA.dash_slam_stun if dashed else DATA.slam_stun
			visible = true
			enemy.slammed_into(hit.get_normal(), maxi(1, roundi(enemy.max_hp * DATA.slam_hp_ratio)), _stun_left)
		return


## 벽 쪽으로 파고드는 속도(px/s). 스치면 작다.
static func impact_speed(motion: Vector2, normal: Vector2) -> float:
	return maxf(0.0, -motion.dot(normal))


func _tick(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _stun_left <= 0.0:
		return
	_stun_left -= delta
	_t += delta
	visible = _stun_left > 0.0
	queue_redraw()


## 머리 위를 도는 별(기절 표시).
func _draw() -> void:
	for i in star_count:
		var at: Vector2 = Vector2.from_angle(_t * star_speed + TAU * i / star_count) * star_orbit + Vector2(0, -star_height)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -2.5), at + Vector2(2, 0), at + Vector2(0, 2.5), at + Vector2(-2, 0)]), star_color)
