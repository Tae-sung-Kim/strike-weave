class_name EnemyAttack
extends Resource
# 적 공격 하나: 가까워지면 준비(예고) → 공격 → 쉬기. 대미지는 이 공격으로만 준다.

enum Kind { DASH, SLAM, SHOOT }

@export var kind: Kind = Kind.DASH
## 타깃이 이 거리(px) 안에 들어오면 준비를 시작한다(SHOOT는 사거리).
@export var trigger_range: float = 90.0
## 준비(예고) 시간(초). 이 동안 멈춰 있고 예고 그림이 보인다.
@export var windup_time: float = 0.5
@export var damage: int = 10
## 공격 뒤 쉬는 시간(초). 이 동안 멈춰 있다.
@export var recover_time: float = 0.6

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
