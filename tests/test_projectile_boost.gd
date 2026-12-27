extends GutTest
# 날아가는 스킬 투사체는 쏠 때의 콤보 강화 값(대미지 비율·센 타격)으로 맞는다. 맞기 전에 다른 공격을 써도 바뀌지 않는다.

var _amounts: Array[int] = []


func _on_damage(amount: int, _at: Vector2, _multiplier: float, _is_skill: bool) -> void:
	_amounts.append(amount)


func _enemy(at: Vector2) -> Enemy:
	var enemy: Enemy = (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate()
	enemy.data = load("res://data/enemies/tank.tres")
	enemy.position = at
	add_child_autofree(enemy)
	return enemy


func test_bolt_keeps_boost_from_cast() -> void:
	var p: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(p)
	var pool: ProjectilePool = ProjectilePool.new()
	add_child_autofree(pool)
	p.caster.projectiles = pool
	var bolt: SkillData = load("res://data/skills/magic_bolt.tres")
	for i in 3:
		p.caster.use(bolt, 0.0)
	assert_lt(p.caster.boost.damage_mult, 1.0, "강화되면 하나당 대미지가 줄어든다")
	# 폭발·평타에 같이 맞지 않게 서로 떨어뜨린다.
	var left: Vector2 = Vector2(-300, 0)
	var right: Vector2 = Vector2(300, 0)
	var shots: Array[Node] = pool.get_children()
	Events.damage_dealt.connect(_on_damage)
	(shots[-1] as Projectile)._on_hit.call(_enemy(left), left)
	p.caster.use(p.weapon.basic_attack, 0.0)
	(shots[-2] as Projectile)._on_hit.call(_enemy(right), right)
	Events.damage_dealt.disconnect(_on_damage)
	assert_eq(_amounts.size(), 2)
	assert_eq(_amounts[1], _amounts[0], "평타를 쓴 뒤에 맞아도 같은 대미지")
	assert_eq(p.caster.boost.damage_mult, 1.0, "맞은 뒤 지금 강화 값은 그대로")
