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
@export_group("Screen")
## 타격 강도별 화면 흔들림(px). LIGHT는 흔들리지 않는다. 설정 창에서 끌 수 있다(shake).
@export_range(0.0, 6.0, 0.1) var shake_heavy: float = 1.5
@export_range(0.0, 6.0, 0.1) var shake_finisher: float = 3.0
@export_range(0.02, 0.4, 0.01) var shake_hit_time: float = 0.1
## 처치(FINISHER)·콤보 강화 때 살짝 확대했다 돌아오는 카메라 펀치: 확대 비율과 시간(초). 0 = 꺼짐(기본: 멀미 때문에 끄고 KillBursts 연출로 대신함).
@export_range(0.0, 0.1, 0.005) var punch_zoom: float = 0.0
@export_range(0.03, 0.4, 0.01) var punch_duration: float = 0.12
## 웨이브의 마지막 적·보스를 잡으면 느려지는 처치 슬로모: 속도 배율과 시간(실제 초).
@export_range(0.05, 1.0, 0.05) var slowmo_scale: float = 0.3
@export_range(0.0, 1.0, 0.05) var slowmo_duration: float = 0.3
## 완벽 회피(회피 무적 중 맞을 뻔한 공격을 피함) 슬로모 시간(실제 초, 배율은 slowmo_scale). 0이면 끔.
@export_range(0.0, 1.0, 0.05) var perfect_dodge_slowmo: float = 0.35
@export_group("Spark")
## 타격 불꽃 크기 배율과 개수(강도별). LIGHT는 기본(1, 1개).
@export_range(0.5, 3.0, 0.1) var spark_scale_heavy: float = 1.3
@export_range(0.5, 3.0, 0.1) var spark_scale_finisher: float = 1.7


## 타격 강도별 화면 흔들림(px). LIGHT는 0.
func shake_for(strength: int) -> float:
	return [0.0, shake_heavy, shake_finisher][clampi(strength, 0, 2)]


## 타격 강도별 불꽃 크기 배율과 개수.
func spark_scale_for(strength: int) -> float:
	return [1.0, spark_scale_heavy, spark_scale_finisher][clampi(strength, 0, 2)]


func spark_count_for(strength: int) -> int:
	return clampi(strength, 0, 2) + 1
@export_group("Numbers")
## 대미지 숫자: 이 값(대미지)마다 글자가 1pt 커진다(0 = 끔). 최대 number_size_max_bonus까지.
@export_range(0.0, 50.0, 1.0) var number_size_step: float = 10.0
@export_range(0, 12, 1) var number_size_max_bonus: int = 3
