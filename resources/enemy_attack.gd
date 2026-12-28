class_name EnemyAttack
extends Resource
# 적 공격 하나: 가까워지면 준비(예고) → 공격 → 쉬기. 대미지는 이 공격으로만 준다.

## RING = 사방으로 ring_count발(투사체 필드 사용), SUMMON = summon_enemy를 summon_count마리 부른다.
## BLINK = 준비 시작 때 타깃 자리에 slam_radius 원을 찍고, 끝나면 그 자리로 순간이동해 내려찍는다.
## PATCH = 준비 시작 때 타깃 자리에 slam_radius 원을 찍고, 끝나면 그 자리에 지역 속성 지형을 patch_time초 동안 깐다(대미지 없음, 효과는 지형이 준다). 지형 크기는 Arena의 terrain_radius라서 slam_radius를 그 값과 맞춘다(tests/test_boss_patch.gd가 확인).
## SLAM·RING·SUMMON·BLINK는 준비 중 slam_radius 원으로 예고한다(BLINK는 타깃 자리에).
enum Kind { DASH, SLAM, SHOOT, RING, SUMMON, BLINK, PATCH }

@export var kind: Kind = Kind.DASH
## 타깃이 이 거리(px) 안에 들어오면 준비를 시작한다(SHOOT는 사거리).
@export var trigger_range: float = 90.0
## 준비(예고) 시간(초). 이 동안 멈춰 있고 예고 그림이 보인다.
@export var windup_time: float = 0.5
@export var damage: int = 10
## 공격 뒤 쉬는 시간(초). 이 동안 멈춰 있다.
@export var recover_time: float = 0.6
## 동시 공격 수(RunData.enemy_attack_limit)에서 차지하는 몫. 피하기 어려운 공격은 크게 해서 동시에 적게 나오게 한다.
@export var turn_cost: int = 1

@export_group("Dash")
@export var dash_speed: float = 300.0
@export var dash_distance: float = 120.0

@export_group("Slam")
@export var slam_radius: float = 45.0

@export_group("Shoot")
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 140.0
## 투사체 수명(초). 벽에 닿아도 사라진다.
@export var projectile_lifetime: float = 3.0
## 쏘기 예고 선 길이(px).
@export var aim_line_length: float = 24.0
## 한 번에 쏘는 수와 부채꼴 전체 각도(도). 1발이면 조준 방향 그대로.
@export var shot_count: int = 1
@export var spread_deg: float = 0.0

@export_group("Ring")
@export var ring_count: int = 12

@export_group("Patch")
## 지형이 남는 시간(초). 지형 크기는 Arena의 terrain_radius라서 slam_radius를 그와 맞춘다.
@export var patch_time: float = 6.0

@export_group("Summon")
@export var summon_enemy: EnemyData
@export var summon_count: int = 3
## 내 주변 이 반지름(px) 안에 나온다.
@export var summon_radius: float = 40.0


## 쏘기 방향들: dir을 가운데로 spread_deg 부채꼴에 shot_count발을 고르게.
func shot_dirs(dir: Vector2) -> Array[Vector2]:
	var dirs: Array[Vector2] = []
	var count: int = maxi(1, shot_count)
	if count == 1:
		dirs.append(dir)
		return dirs
	var spread: float = deg_to_rad(spread_deg)
	for i in count:
		dirs.append(dir.rotated(-spread / 2.0 + spread * i / (count - 1)))
	return dirs
