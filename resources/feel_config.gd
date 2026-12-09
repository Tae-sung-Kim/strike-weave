class_name FeelConfig
extends Resource
# 타격감 값 모음. 디버그 패널(F1)이 @export 숫자를 자동으로 슬라이더로 만든다. 값을 추가하면 패널은 고치지 않아도 된다.
# 연결 상태: hit_flash_duration·knockback_*·shake_*·hitstop_*는 지금 쓰임.

@export_group("Hitstop")
## 히트스톱(초): 일반 타(LIGHT) / 강한 스킬(HEAVY) / 처치한 타(FINISHER). SkillData.hit_strength로 스킬마다 정함.
@export_range(0.0, 0.3, 0.005) var hitstop_light: float = 0.05
@export_range(0.0, 0.3, 0.005) var hitstop_heavy: float = 0.08
@export_range(0.0, 0.3, 0.005) var hitstop_finisher: float = 0.12
@export_group("Shake")
## 플레이어가 맞을 때 화면 흔들림 세기(px)와 시간(초).
@export_range(0.0, 10.0, 0.1) var shake_strength: float = 3.0
@export_range(0.0, 1.0, 0.01) var shake_duration: float = 0.15
@export_group("Knockback")
## 적 넉백 배율(스킬 넉백 × 이 값)과 감속(px/s²).
@export_range(0.0, 3.0, 0.05) var knockback_force: float = 1.0
@export_range(100.0, 3000.0, 10.0) var knockback_decay: float = 900.0
@export_group("Flash")
## 적이 맞을 때 하얀 번쩍임 시간(초).
@export_range(0.0, 0.5, 0.005) var hit_flash_duration: float = 0.06


## 타격 강도(SkillData.HitStrength 0~2)의 히트스톱 시간(초). 범위를 벗어나면 가까운 쪽.
func hitstop_for(strength: int) -> float:
	return [hitstop_light, hitstop_heavy, hitstop_finisher][clampi(strength, 0, 2)]
@export_group("Hit Reaction")
## 적 경직(초, 넉백 저항만큼 줄어든다): 맞는 동안 이동과 공격 준비가 멈춘다.
@export_range(0.0, 0.5, 0.01) var hitstun_duration: float = 0.12
## 찌그러짐: 맞는 방향으로 이만큼 납작해지고(0.3 = 30%) 이 시간 동안 튕기며 돌아온다.
@export_range(0.0, 0.6, 0.01) var squash_amount: float = 0.3
@export_range(0.05, 0.6, 0.01) var squash_duration: float = 0.18
@export_group("Sound")
## 효과음 버스(SFX) 음량(0~1.5, 1 = 그대로). 설정 창의 전체 음량과 별개.
@export_range(0.0, 1.5, 0.05) var sfx_volume: float = 1.0
@export_group("Input")
## 못 쓴 스킬·회피 입력을 이 시간(초) 동안 기억했다가 가능해지면 바로 쓴다.
@export_range(0.0, 0.4, 0.01) var input_buffer_time: float = 0.12
