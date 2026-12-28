class_name GroundReactor
extends RefCounted
# 책임: 속성 스킬이 닿은 지형의 바닥 반응(GroundReaction): 위의 적에게 대미지·상태, 지형을 잠깐 바꿨다 되돌리기.
# 판정은 TerrainField, 그림은 TerrainPatch이고 여기서 둘을 같이 바꾼다. 되돌리는 시간은 patch의 Tween이라 지도가 새로 깔리면 같이 사라진다.

var field: TerrainField
var enemies: Node
var effects: EffectPool


## at을 중심으로 반지름 radius에 tags 속성 스킬이 닿았다. damage = 무기 대미지. patches = 지금 깔린 지형 그림들.
func touch(patches: Array[Node], tags: Array[StringName], at: Vector2, radius: float, damage: int) -> void:
	# 겹친 지형(보스가 깐 것) 때문에 한 번에 두 번 다치지 않게 기억한다.
	var already: Array[Enemy] = []
	for node in patches:
		var patch: TerrainPatch = node as TerrainPatch
		if patch == null or patch.resting or patch.position.distance_to(at) > patch.radius + radius:
			continue
		for reaction: GroundReaction in patch.kind.reactions:
			if reaction.element_tag in tags:
				_react(patch, reaction, damage, already)
				break


func _react(patch: TerrainPatch, reaction: GroundReaction, damage: int, already: Array[Enemy]) -> void:
	var at: Vector2 = patch.position
	Events.ground_reacted.emit()
	Events.reaction_triggered.emit(patch.tr(reaction.display_name), at, reaction.color)
	if reaction.effect_scene != null and effects != null:
		effects.play(reaction.effect_scene, at, Vector2.ZERO, Color.WHITE, 1.5)
	var amount: int = roundi(damage * reaction.damage_ratio)
	for child in enemies.get_children():
		var enemy: Enemy = child as Enemy
		if enemy == null or enemy in already or enemy.is_dead() or enemy.global_position.distance_to(at) > patch.radius:
			continue
		already.append(enemy)
		if reaction.target_effect != null and effects != null:
			effects.play(reaction.target_effect, enemy.global_position, Vector2.ZERO, Color.WHITE)
		if reaction.enemy_status != null and not enemy.data.is_boss:
			enemy.apply_status(reaction.enemy_status as StatusEffect, 0)
		if amount > 0:
			enemy.take_damage(amount, Vector2.ZERO)
			Events.damage_dealt.emit(amount, enemy.global_position, 1.0, false)
	_change(patch, reaction)


func _change(patch: TerrainPatch, reaction: GroundReaction) -> void:
	var original: TerrainData = patch.kind
	patch.resting = true
	if reaction.vanishes:
		patch.vanished = true
		field.remove_zone(patch.position, original)
		patch.modulate.a = patch.vanished_alpha
	elif reaction.becomes != null:
		_swap(patch, original, reaction.becomes as TerrainData)
	var tween: Tween = patch.create_tween()
	tween.tween_interval(reaction.change_time)
	tween.tween_callback(_restore.bind(patch, original, reaction.vanishes))


func _restore(patch: TerrainPatch, original: TerrainData, vanished: bool) -> void:
	patch.resting = false
	patch.vanished = false
	patch.modulate.a = 1.0
	if vanished:
		field.add_zone(patch.position, original)
	elif patch.kind != original:
		_swap(patch, patch.kind, original)


func _swap(patch: TerrainPatch, from: TerrainData, to: TerrainData) -> void:
	field.remove_zone(patch.position, from)
	field.add_zone(patch.position, to)
	patch.setup(to, patch.radius)
