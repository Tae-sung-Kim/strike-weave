class_name LeaderboardScore
extends RefCounted
# 책임: 리더보드에 올릴 점수 만들기(순위표 이름, 점수 숫자, 부가 정보)와 말이 안 되는 기록 거르기. 네트워크는 없다.
# 판이 끝나면 Events.leaderboard_score_ready로 알린다. 지금은 받는 곳이 없고, 스팀을 붙일 때 그쪽이 받아서 올린다(docs/GDD.md 리더보드).


## 순위표 이름. 보스 러시는 각성마다 따로(boss_rush_3), 무한 모드는 하나. 순위가 없는 모드는 "".
static func board(mode: GameMode, tier_index: int) -> String:
	if mode.leaderboard_id == "":
		return ""
	return "%s_%d" % [mode.leaderboard_id, tier_index] if mode.tier_count > 0 else mode.leaderboard_id


## 점수 숫자. 무한 모드 = 클리어한 가장 높은 단계(높을수록 위). 체크포인트에서 시작한 판이 시간에서 유리해서 시간은 순위에 넣지 않는다.
## 보스 러시 = 클리어 시간(밀리초, 낮을수록 위).
static func score(mode: GameMode, progress: int, time: float) -> int:
	return progress if mode.endless else roundi(time * 1000.0)


## 말이 되는 기록인가: 실제로 지나온 단계(보스) 수 × 최소 시간보다 오래 걸렸다.
static func plausible(mode: GameMode, played: int, time: float) -> bool:
	return played > 0 and time >= played * mode.leaderboard_min_seconds


## 판 기록을 리더보드 점수로 알린다. played = 이번 판에 실제로 깬 단계(보스) 수. 순위가 없거나 걸러지면 아무것도 안 한다. 알렸으면 true.
static func submit(mode: GameMode, weapon_id: String, tier_index: int, progress: int, played: int, time: float) -> bool:
	var name: String = board(mode, tier_index)
	if name == "" or not plausible(mode, played, time):
		return false
	# 부가 정보: 판 시간(밀리초), 무기 번호(RunData.weapons 순서, 없으면 -1).
	var weapon_index: int = -1
	for i in RunManager.RUN.weapons.size():
		if String(RunManager.RUN.weapons[i].id) == weapon_id:
			weapon_index = i
	Events.leaderboard_score_ready.emit(name, score(mode, progress, time), PackedInt32Array([roundi(time * 1000.0), weapon_index]))
	return true
