class_name ReactionEffects
extends RefCounted
# 책임: 속성 반응 연출과 효과: 상태 지우기, 이름 글자, 이펙트, 주변 적(맞은 적 제외)에게 대미지·상태.
# 주변 대미지는 콤보·반응을 다시 거치지 않는다(연쇄 방지).

const MAX_HITS: int = 32

## 이번 프레임에 이미 그린 [이펙트 씬, 적]. 뭉친 적을 여럿 맞히면 같은 적에게 똑같은 이펙트가 같은 자리에 수십 겹 쌓여 느려진다(30마리에서 한 번에 146개).
static var _shown: Dictionary = {}
static var _shown_frame: int = -1


static func apply(reaction: ReactionRule, enemy: Enemy, amount: int, world: World2D, hit_mask: int, effect_pool: EffectPool) -> void:
	var at: Vector2 = enemy.global_position
	if reaction.consume_status:
		enemy.remove_status(reaction.status_tag)
	Events.reaction_triggered.emit(enemy.tr(reaction.display_name), at, reaction.color)
	Events.reaction_seen.emit(reaction.display_name)
	if reaction.effect_scene != null and effect_pool != null:
		effect_pool.play(reaction.effect_scene, at, Vector2.ZERO, Color.WHITE)
	if reaction.radius <= 0.0:
		return
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = reaction.radius
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = hit_mask
	query.transform = Transform2D(0.0, at)
	var splash: int = roundi(amount * reaction.splash_ratio)
	for hit in world.direct_space_state.intersect_shape(query, MAX_HITS):
		var other: Enemy = hit["collider"] as Enemy
		if other == null or other == enemy or other.is_dead():
			continue
		if splash > 0:
			# 평타 값으로 보낸다: 주변 적 수만큼 스킬 흔들림·멈춤이 겹치지 않게.
			Events.damage_dealt.emit(other.take_damage(splash, Vector2.ZERO), other.global_position, 1.0, false)
		if reaction.splash_status != null:
			other.apply_status(reaction.splash_status, splash)
		if reaction.target_effect != null and effect_pool != null and _first_this_frame(reaction.target_effect, other):
			effect_pool.play(reaction.target_effect, other.global_position, Vector2.ZERO, Color.WHITE)


## 이 적에게 이 이펙트를 이번 프레임에 처음 그리나. 처음이면 기억한다.
static func _first_this_frame(scene: PackedScene, enemy: Enemy) -> bool:
	if _shown_frame != Engine.get_process_frames():
		_shown_frame = Engine.get_process_frames()
		_shown.clear()
	var key: Array = [scene, enemy.get_instance_id()]
	if _shown.has(key):
		return false
	_shown[key] = true
	return true
