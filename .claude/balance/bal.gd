extends Node
# 밸런스 측정 도구(게임에 안 들어간다). 인자 = JSON 하나. 결과는 "BAL {json}" 줄로 낸다. 실행은 run.js가 한다.
# 실험실(kind=lab): 안 움직이는 허수아비에게 스킬·룬 조합을 써서 초당 대미지를 잰다.
# 실전(kind=run): 진짜 입력으로 한 판을 플레이한다.
class Aim extends PadAim:
	var at: Vector2 = Vector2(320, 180)
	func point(_f: Vector2, _m: Vector2, _l: float) -> Vector2:
		return at

const HOME: Vector2 = Vector2(260, 180)
const DT: float = 1.0 / 60.0
var c: Dictionary
var aim: Aim = Aim.new()
var a: Arena
var p: Player
var held: String = ""
var all: Dictionary = {}
var runes: Dictionary = {}

func _ready() -> void:
	process_physics_priority = -100
	process_mode = Node.PROCESS_MODE_ALWAYS
	c = JSON.parse_string(OS.get_cmdline_user_args()[0])
	seed(int(c.get("seed", 1)))
	SaveManager.save_path = "user://zz_tmp_bal_%d.dat" % OS.get_process_id()
	SaveManager.data = SaveData.defaults()
	AudioServer.set_bus_mute(0, true)
	for s in LoadoutSetup.all_skills(RunManager.RUN):
		all[String(s.id)] = s
	for r in LoadoutSetup.all_runes(RunManager.RUN):
		runes[String(r.id)] = r
	_patch()
	var d: Dictionary = SaveManager.data
	for k in ["hitstop", "shake", "dodge_fx", "kill_fx", "damage_numbers"]:
		d["settings"][k] = false
	d["settings"]["tutorial_done"] = true
	var w: String = c["weapon"]
	d["unlocked_weapons"] = [w]
	d["selected_weapon"] = w
	d["weapon_levels"] = {w: int(c.get("level", 0))}
	d["unlocked_skills"] = all.keys()
	var stage: int = int(c.get("stage", 1))
	d["weapon_stages"] = {w: {"unlocked": stage, "selected": stage}}
	RunManager.selected_mode = int(c.get("mode", 0))
	if c.has("tier"):
		d["unlocked_tier"] = int(c["tier"])
		d["selected_tier"] = int(c["tier"])
	if c.has("loadout"):
		d["loadouts"] = {w: c["loadout"]}
		for e in c["loadout"]:
			d["skill_levels"][e["skill"]] = int(c.get("skill_level", 0))
	if c.has("acc"):
		d["accessories"] = c["acc"]
		var worn: Dictionary = {}
		for it in c["acc"]:
			worn[AccessoryBonus.slot_key(AccessoryBonus.find(RunManager.RUN.accessories, it["id"]).slot)] = int(it["uid"])
		d["equipped_accessories"] = worn
	if c["kind"] == "run":
		_watch_run()
	a = load("res://scenes/arena/arena.tscn").instantiate()
	add_child(a)
	p = a.player
	add_child(aim)
	p._pad = aim
	if c["kind"] == "lab":
		_lab()

## 후보 수치 시험: 메모리에서만 바꾼다(파일은 그대로). set = [[경로, 속성, 값]], react = [[상태, 속성 태그, 속성, 값]], boss_hp = 보스 체력 배율.
var keep: Array[Resource] = []

func _patch() -> void:
	for x in c.get("set", []):
		var res: Resource = load(x[0])
		assert(x[1] in res, "없는 속성: %s" % x[1])
		res.set(x[1], x[2])
		keep.append(res)
	if c.has("react"):
		var table: ComboTable = load("res://data/skills/combo_table.tres")
		keep.append(table)
		for x in c["react"]:
			var n: int = 0
			for rule in table.reactions:
				if rule.status_tag == StringName(x[0]) and rule.element_tag == StringName(x[1]):
					rule.set(x[2], x[3])
					n += 1
			assert(n == 1, "반응을 못 찾음")
	for x in c.get("elem_drop", []):
		var el: ElementData = load("res://data/elements/%s.tres" % x[0])
		var left: Array[StatusEffect] = el.effects.filter(func(e: StatusEffect) -> bool: return e.tag not in x[1])
		assert(left.size() < el.effects.size(), "뺄 상태가 없음")
		el.effects = left
		keep.append(el)
	for x in c.get("theme", []):
		for band in load("res://data/stages/default.tres").bands:
			if band.from_stage == int(x[0]):
				band.theme_scale = x[1]
				keep.append(band)
	if c.has("boss_hp"):
		for f in DirAccess.get_files_at("res://data/enemies"):
			var e: EnemyData = load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
			if e != null and e.is_boss:
				e.max_hp = roundi(e.max_hp * float(c["boss_hp"]))
				keep.append(e)

func _out(r: Dictionary) -> void:
	print("BAL ", JSON.stringify(r))

# ---------- 실험실 ----------
var dealt: float = 0.0
var casts: int = 0
var direct: float = 0.0

func _skill(e: Variant) -> SkillData:
	var id: String = e if e is String else e[0]
	var s: SkillData = SkillUpgrade.leveled(all[id], int(c.get("skill_level", 0)), RunManager.RUN)
	return s.with_element(runes[e[1]]) if e is Array and e[1] != "" else s

func _lab() -> void:
	for i in 5:
		await get_tree().physics_frame
	a.set_physics_process(false)
	for n in a.map_nodes:
		n.queue_free()
	a.map_nodes.clear()
	a.room_walls.set_shape(Arena.ROOM_BOUNDS, PackedVector2Array())
	a._shape = PackedVector2Array()
	for ch in a.pool.get_children():
		ch.queue_free()
	await get_tree().physics_frame
	Events.enemy_hurt.connect(func(n: int) -> void: dealt += n)
	Events.skill_used.connect(func(_i: int, _c: float) -> void: casts += 1)
	Events.skill_damage_dealt.connect(func(n: int, _b: bool, _s: SkillData) -> void: direct += n)
	var base: EnemyData = load("res://data/enemies/charger.tres").duplicate()
	base.max_hp = 100000000
	base.attack = null
	base.move_speed = 0.0
	base.contact_damage = 0
	a.pool.power = 1.0
	a.pool.zone = null
	for job in c["jobs"]:
		var r: Dictionary = {"id": job["id"], "weapon": c["weapon"]}
		for dist in job.get("dists", [30, 90]):
			for n in job.get("counts", [1, 5]):
				r["%d_%d" % [dist, n]] = await _dps(job["skills"], float(dist), int(n), base, float(job.get("secs", 20)))
				r["c%d_%d" % [dist, n]] = [casts, snappedf(direct / maxi(1, casts), 0.1), p.caster.damage]
		_out(r)
	get_tree().quit()

func _dps(ids: Array, dist: float, count: int, base: EnemyData, secs: float) -> float:
	var skills: Array[SkillData] = []
	for e in ids:
		skills.append(_skill(e))
	while skills.size() < 5:
		skills.append(null)
	p.global_position = HOME
	Events.skill_slots_changed.emit(skills)
	Events.cooldowns_reset.emit()
	for i in p._cooldowns.size():
		p._cooldowns[i] = 0.0
	var spots: Array[Vector2] = [Vector2.ZERO, Vector2(20, 0), Vector2(0, 20), Vector2(0, -20), Vector2(14, 34)]
	var dummies: Array[Enemy] = []
	for i in count:
		dummies.append(a.pool.acquire(base, HOME + Vector2(dist, 0) + spots[i], p))
	await get_tree().physics_frame
	dealt = 0.0
	casts = 0
	direct = 0.0
	var frames: int = int(secs / DT)
	for f in frames:
		if held != "":
			Input.action_release(held)
			held = ""
		for i in count:
			dummies[i].global_position = HOME + Vector2(dist, 0) + spots[i]
		if not p.caster.is_dashing():
			p.global_position = HOME
		p.health._hp = p.health.max_hp
		aim.at = dummies[0].global_position
		_press_best(dummies[0], skills, INF, false)
		Input.action_press("attack")
		await get_tree().physics_frame
	var got: float = dealt
	if held != "":
		Input.action_release(held)
		held = ""
	Input.action_release("attack")
	for e in dummies:
		e.queue_free()
	a.projectile_pool.clear()
	p.caster.rain.clear()
	for i in 60:
		await get_tree().physics_frame
	return snappedf(got / secs, 0.1)

## 쓸 수 있는 스킬 중 순서 배율이 가장 높은 것을 누른다. 눌렀으면 true.
func _press_best(e: Enemy, skills: Array, dist: float, blocks: bool) -> bool:
	if Engine.get_physics_frames() % 6 != 0:
		return false
	var pick: int = -1
	var top: float = 0.0
	for i in skills.size():
		var s: SkillData = skills[i]
		if s == null or p._cooldowns[i] > 0.0:
			continue
		if s.action == SkillData.Action.BLOCK and s.damage_multiplier <= 0.0 and not blocks and dist != INF:
			continue
		if dist != INF and dist > _reach(s):
			continue
		var m: float = p.caster.combo_on(e, s)["multiplier"] * maxf(0.3, s.damage_multiplier)
		if m > top:
			top = m
			pick = i
	if pick < 0:
		return false
	held = "skill_%d" % (pick + 1)
	Input.action_press(held)
	return true

func _reach(s: SkillData) -> float:
	if s.action == SkillData.Action.RAIN:
		return s.rain_range * 0.8
	if s.action == SkillData.Action.SLAM:
		return maxf(s.cast_range, 45.0)
	if s.dash_distance > 0.0:
		return maxf(50.0, s.dash_distance)
	if s.projectile_scene != null:
		return 150.0 if s.projectile_range <= 0.0 else minf(150.0, s.projectile_range * 0.9)
	return maxf(45.0, s.area + 18.0)

# ---------- 실전 ----------
var t: float = 0.0
var hurt: int = 0
var lost: int = 0
var good: int = 0
var dmg_skill: float = 0.0
var dmg_all: float = 0.0
var per_skill: Dictionary = {}
var side: float = 1.0
var stuck: float = 0.0
var was: Vector2
var seen: Dictionary = {}
var best_stage: int = 0
var done: bool = false
var strafe: float = 0.0
var sight: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(Vector2.ZERO, Vector2.ZERO, 32)

func _watch_run() -> void:
	Events.combo_landed.connect(func(m: float, _at: Vector2) -> void: good += 1 if m > 1.0 else 0)
	Events.player_hurt.connect(func(n: int) -> void:
		hurt += 1
		lost += n)
	Events.enemy_hurt.connect(func(n: int) -> void: dmg_all += n)
	Events.skill_damage_dealt.connect(func(n: int, _b: bool, s: SkillData) -> void:
		dmg_skill += n
		per_skill[String(s.id)] = per_skill.get(String(s.id), 0) + n)
	Events.stage_clear_offered.connect(func(_o: Dictionary) -> void: _end("clear"))
	Events.wave_cleared.connect(func(i: int) -> void: best_stage = i + 1)
	Events.wave_timed_out.connect(func(_i: int) -> void:
		if int(c.get("mode", 0)) == 0:
			_end("timeout"))
	Events.run_ended.connect(func(v: bool) -> void: _end("win" if v else "dead"))

func _end(why: String) -> void:
	if done:
		return
	done = true
	var left: float = 0.0
	for e in a.pool.get_children():
		if e is Enemy and not e.is_dead() and e.data.is_boss:
			left = float(e._hp) / e.max_hp
	_out({"id": c.get("id", ""), "weapon": c["weapon"], "stage": c.get("stage", 1), "level": c.get("level", 0), "end": why, "t": snappedf(t, 0.1), "hurt": hurt, "lost": lost, "hp": p.health._hp, "max": p.health.max_hp, "good": good, "skill_share": snappedf(dmg_skill / maxf(1.0, dmg_all), 0.01), "waves": best_stage, "kills": RunManager._kills, "gold": RunManager.pending_reward(true), "boss_left": snappedf(left, 0.01), "per": per_skill})
	get_tree().quit()

func _walk(dir: Vector2) -> void:
	for pair in [["move_left", -dir.x], ["move_right", dir.x], ["move_up", -dir.y], ["move_down", dir.y]]:
		if pair[1] > 0.15:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])

func _physics_process(delta: float) -> void:
	if done or p == null or c["kind"] != "run" or get_tree().paused:
		return
	t += delta
	if t > float(c.get("max", 240)):
		_end("limit")
		return
	if held != "":
		Input.action_release(held)
		held = ""
	var pos: Vector2 = p.global_position
	var center: Vector2 = Vector2(320, 180) - pos
	var melee: bool = p.weapon.basic_attack.range_type == SkillData.RangeType.MELEE
	var best: Enemy = null
	var score: float = INF
	var danger: Vector2 = Vector2.ZERO
	var near: int = 0
	var skill: float = float(c.get("dodge", 0.7))
	for e in a.pool.get_children():
		if not (e is Enemy) or e.is_dead():
			continue
		var gap: Vector2 = pos - e.global_position
		var dist: float = gap.length()
		near += 1 if dist < 45.0 else 0
		# 멀리서 쏘는 적은 조금 먼저 잡는다.
		var s: float = dist - (40.0 if e.data.attack != null and e.data.attack.projectile_scene != null else 0.0)
		if s < score:
			score = s
			best = e
		if e.attacker.is_winding_up():
			if not seen.has(e):
				seen[e] = randf() < skill
			if seen[e] and e.attacker._timer < 0.14 and dist < (110.0 if e.data.is_boss else 80.0):
				danger += gap.normalized()
		elif e.attacker.is_dashing() and seen.get(e, false) and dist < 45.0:
			danger += gap.normalized()
		else:
			seen.erase(e)
	if best == null:
		Input.action_release("attack")
		_walk(center.limit_length(1.0) if center.length() > 20.0 else Vector2.ZERO)
		return
	aim.at = best.global_position
	var to: Vector2 = best.global_position - pos
	var big: float = 14.0 * best.body_scale() - 10.0
	var gap_to: float = maxf(0.0, to.length() - maxf(0.0, big))
	var reach: float = 34.0 if melee else 125.0
	sight.from = pos
	sight.to = best.global_position
	var blocked: bool = not a.get_world_2d().direct_space_state.intersect_ray(sight).is_empty()
	var dir: Vector2 = Vector2.ZERO
	if gap_to > reach or (blocked and not melee):
		dir = to.normalized()
	elif not melee and gap_to < 65.0:
		dir = (-to.normalized() + center / 160.0).normalized()
	# 총알 비키기.
	for b in a.projectile_pool.get_children():
		if b is Projectile and b._active and b._source != null:
			var rel: Vector2 = pos - b.global_position
			if rel.length() < 85.0 and rel.dot(b._velocity) > 0.0 and absf(rel.cross(b._velocity.normalized())) < 15.0:
				if not seen.has(b):
					seen[b] = randf() < skill
				if seen[b]:
					var cut: Vector2 = b._velocity.normalized().orthogonal()
					dir = (dir * 0.3 + cut * (1.0 if rel.dot(cut) >= 0.0 else -1.0)).normalized()
					break
		elif b is Projectile:
			seen.erase(b)
	# 막히면 옆으로 돈다.
	if dir != Vector2.ZERO and pos.distance_to(was) < 0.4 and p._motion_left <= 0.0:
		stuck += delta
	else:
		stuck = maxf(0.0, stuck - delta * 0.5)
	was = pos
	if stuck > 0.2 or (blocked and dir != Vector2.ZERO):
		dir = (dir * 0.6 + dir.orthogonal() * side).normalized()
		if stuck > 1.0:
			side = -side
			stuck = 0.25
	if danger != Vector2.ZERO:
		Input.action_release("attack")
		var away: Vector2 = (danger.normalized().orthogonal() * side + danger.normalized() * 0.6 + center / 200.0).normalized()
		_walk(away)
		if p._dodge_cooldown_left <= 0.0:
			held = "dodge"
			Input.action_press(held)
		else:
			_press_block()
		return
	_walk(dir)
	if _press_best(best, p.skills, gap_to, near >= 3):
		return
	if gap_to < reach + 8.0 and not blocked and dir == Vector2.ZERO:
		Input.action_press("attack")
	else:
		Input.action_release("attack")

func _press_block() -> void:
	for i in p.skills.size():
		if p.skills[i] != null and p.skills[i].action == SkillData.Action.BLOCK and p._cooldowns[i] <= 0.0:
			held = "skill_%d" % (i + 1)
			Input.action_press(held)
			return
