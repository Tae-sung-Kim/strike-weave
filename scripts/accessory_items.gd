class_name AccessoryItems
extends RefCounted
# 순수 함수: 장신구 낱개(세이브 한 줄). item = {"uid": int, "id": String, "roll": 0~1, "opts": [{"stat", "element", "roll"}]}.
# roll은 범위 안 위치(0 = 최소, 1 = 최대)라 수치 범위를 .tres에서 고쳐도 세이브는 그대로 쓴다.


## def의 장신구 하나를 새로 뽑는다(uid 없음). rare = 보스 전리품 또는 조합 결과(옵션 많이). trophy면 수치 하한을 올린다.
## min_roll = 기본 능력치만의 하한(조합).
static func roll(def: AccessoryData, rules: AccessoryRules, rng: RandomNumberGenerator, rare: bool, min_roll: float = 0.0) -> Dictionary:
	var floor_roll: float = rules.trophy_roll_floor if def.boss_trophy else 0.0
	var top: float = maxf(floor_roll, def.roll_cap)
	var count: int = rng.randi_range(rules.rare_options_min, rules.rare_options_max) if rare else rng.randi_range(rules.drop_options_min, rules.drop_options_max)
	var pool: Array[AccessoryAffix] = rules.affixes.duplicate()
	var opts: Array = []
	for i in mini(count, pool.size()):
		var pick: AccessoryAffix = pool.pop_at(_weighted(pool, rng))
		opts.append({"stat": String(pick.stat), "element": String(pick.element), "roll": rng.randf_range(floor_roll, top)})
	return {"id": String(def.id), "roll": rng.randf_range(maxf(floor_roll, min_roll), top), "opts": opts}


## 옵션 한 줄의 수치(그 옵션 종류를 rules에서 찾는다, 없으면 0).
static func option_value(opt: Dictionary, rules: AccessoryRules) -> float:
	var affix: AccessoryAffix = find_affix(rules, StringName(opt["stat"]), StringName(opt["element"]))
	return lerpf(affix.value_min, affix.value_max, opt["roll"]) if affix != null else 0.0


static func find_affix(rules: AccessoryRules, stat: StringName, element: StringName) -> AccessoryAffix:
	for a in rules.affixes:
		if a.stat == stat and a.element == element:
			return a
	return null


## 다음 uid(지금 가진 것 중 가장 큰 값 + 1).
static func next_uid(items: Array) -> int:
	var top: int = 0
	for it in items:
		top = maxi(top, int(it["uid"]))
	return top + 1


static func find(items: Array, uid: int) -> Dictionary:
	for it in items:
		if int(it["uid"]) == uid:
			return it
	return {}


## 조합 결과로 나올 수 있는 장신구: 재료가 모두 보스 전리품이면 같은 부위 전리품, 아니면 같은 부위 일반 장신구.
static func fuse_pool(defs: Array[AccessoryData], slot: AccessoryData.Slot, trophy: bool) -> Array[AccessoryData]:
	var out: Array[AccessoryData] = []
	for d in defs:
		if d != null and d.slot == slot and d.boss_trophy == trophy:
			out.append(d)
	return out


## 세이브 값 정리(옛 형식 변환 포함). raw_owned: 새 형식 = 낱개 배열, 옛 형식(v20~26) = {id: 레벨 1~5}(레벨을 수치 위치로 바꾼다).
## raw_worn: {부위 키: uid}(옛 형식은 id). 돌려주는 값 {"items": [...], "equipped": {...}}.
static func clean(raw_owned: Variant, raw_worn: Variant) -> Dictionary:
	var items: Array = []
	var by_old_id: Dictionary = {}
	if raw_owned is Dictionary:
		for id in raw_owned:
			var level: int = int(raw_owned[id]) if (raw_owned[id] is int or raw_owned[id] is float) else 0
			if not id is String or id == "" or level <= 0:
				continue
			var uid: int = items.size() + 1
			items.append({"uid": uid, "id": id, "roll": clampf((level - 1) / 4.0, 0.0, 1.0), "opts": []})
			by_old_id[id] = uid
	elif raw_owned is Array:
		var seen: Dictionary = {}
		for it in raw_owned:
			if not it is Dictionary or not it.get("id") is String or String(it.get("id")) == "":
				continue
			var uid: int = int(it.get("uid", 0)) if (it.get("uid") is int or it.get("uid") is float) else 0
			if uid <= 0 or seen.has(uid):
				continue
			seen[uid] = true
			var opts: Array = []
			if it.get("opts") is Array:
				for o in it["opts"]:
					if o is Dictionary and o.get("stat") is String:
						opts.append({"stat": o["stat"], "element": String(o.get("element", "")), "roll": clampf(float(o.get("roll", 0.0)), 0.0, 1.0)})
			items.append({"uid": uid, "id": it["id"], "roll": clampf(float(it.get("roll", 0.0)), 0.0, 1.0), "opts": opts})
	var equipped: Dictionary = {}
	if raw_worn is Dictionary:
		for key in ["earring", "ring", "bracelet"]:
			var v: Variant = raw_worn.get(key)
			var uid: int = 0
			if v is String and by_old_id.has(v):
				uid = by_old_id[v]
			elif v is int or v is float:
				uid = int(v)
			if uid > 0 and not find(items, uid).is_empty():
				equipped[key] = uid
	return {"items": items, "equipped": equipped}


## 비중(weight)대로 옵션 하나의 번호를 고른다. 비중이 모두 0이면 균등.
static func _weighted(pool: Array[AccessoryAffix], rng: RandomNumberGenerator) -> int:
	var weights: PackedFloat32Array = []
	for a in pool:
		weights.append(maxf(0.0, a.weight))
	var i: int = rng.rand_weighted(weights)
	return i if i >= 0 else rng.randi_range(0, pool.size() - 1)
