# 책임: 씬 사이 전역 이벤트 시그널 허브. 로직은 두지 않고 시그널 선언만 한다.
extends Node

## 보스 체력이 바뀌었다(나올 때 포함). hp 0 = 보스 바를 숨긴다.
signal boss_health_changed(hp: int, max_hp: int, boss_name: String)
## 적이 죽었다(at = 죽은 자리). RunManager가 드랍을, Arena가 클리어 판정을 한다.
signal enemy_died(data: EnemyData, at: Vector2)
## RunManager가 드랍을 정했다(item = SkillData 또는 ElementData). Arena가 at에 바닥 아이템을 놓는다.
signal loot_dropped(item: Resource, at: Vector2)
## 아레나가 준비됐다. RunManager가 받아서 첫 웨이브를 시작한다.
signal arena_ready()
## 마지막으로 쓴 입력 장치가 바뀌었다(true = 게임패드, false = 키보드·마우스). 화면의 키 이름 표시용.
signal input_device_changed(pad: bool)
## RunManager가 index번 웨이브(0부터, 전체 total개)를 시작하라고 알린다. Arena가 스폰한다.
signal wave_started(wave_index: int, total: int, wave: WaveData)
## Arena가 웨이브의 적을 모두 잡았다고 알린다. 다음은 RunManager가 정한다.
signal wave_cleared(wave_index: int)
## Arena가 웨이브 시간 제한이 끝났다고 알린다(적이 남아 있음). 다음 웨이브를 부를지는 RunManager가 정한다.
signal wave_timed_out(wave_index: int)
## 단계 모드에서 단계를 깬 직후: 클리어 시간·기록을 보여 주고 다음 단계로 갈지 다시 도전할지 고르게 한다(info: stage, time, best, new_record).
signal stage_clear_offered(info: Dictionary)
## choice: &"next" 다음 단계, &"retry" 다시 도전, &"menu" 메인으로.
signal stage_clear_chosen(choice: StringName)
## 다음 방의 속성 지역이 정해졌다(null = 지역 없음, 기본 맵). 웨이브가 시작되기 전에 보낸다.
signal zone_changed(zone: RoomZone)
## 방 전환 암전이 걷히며 새 방이 보일 때(지역 이름 표시용).
signal room_entered(zone: RoomZone)
## 웨이브 사이 회복: 최대 체력 × ratio.
signal player_heal_granted(ratio: float)
signal run_ended(victory: bool)
## 결과 화면에 보여 줄 판 결과: victory, wave, total_waves, kills, level, reward, currency. 게임은 멈춰 있다.
signal run_result_ready(result: Dictionary)
## 메인 화면의 시작, 결과 화면의 다시 하기·메인으로. 화면 전환은 RunManager가 한다.
signal run_start_requested
signal retry_requested
signal main_menu_requested
signal training_requested
## 일시정지 메뉴: Esc·계속하기 = 전환 요청, 결과 = 멈췄는지(RunManager가 정함). 포기 = 다시 하기(true)·메인으로(false).
signal pause_requested
signal pause_changed(paused: bool)
signal run_abandoned(retry: bool)
signal player_health_changed(current: int, max_hp: int)
signal player_died()
## 플레이어가 맞았다(막기·무적 제외). 화면 흔들림·히트스톱용.
signal player_hurt(amount: int)
## 스킬이 배율 ×1이 아닌 콤보(보너스·감소)로 맞혔다. at = 맞은 적 위치. 맞은 적마다 보낸다.
signal combo_landed(multiplier: float, at: Vector2)
## 커서 쪽 적에게 지금 쓰면 어떤지가 바뀌었다. 스킬 칸마다 1 = 보너스, -1 = 감소, 0 = 보통.
signal combo_hints_changed(hints: PackedInt32Array)
## 플레이어 공격(평타 포함)이 적에게 amount 대미지를 줬다. multiplier = 최종 콤보 배율, is_skill = 스킬(평타 아님). 대미지 숫자·작은 흔들림용.
signal damage_dealt(amount: int, at: Vector2, multiplier: float, is_skill: bool)
## 스킬이 적 한 마리에게 대미지를 줬다(평타·반응 튀김 제외). 흡혈이 쓴다.
signal skill_damage_dealt(amount: int, is_boss: bool, skill: SkillData)
## 적의 체력이 깎였다(스킬·평타·반응·상태 이상·지형 모두). 판 요약의 총 대미지가 센다.
signal enemy_hurt(amount: int)
## 무한 모드에서 보스를 잡아 새 시작 지점(stage)이 열렸다.
signal checkpoint_opened(stage: int)
## 리더보드에 올릴 점수가 나왔다(LeaderboardScore). 지금은 받는 곳이 없다(스팀을 붙일 때 받는다).
signal leaderboard_score_ready(board: String, score: int, details: PackedInt32Array)
## 타격 강도(SkillData.HitStrength 값)와 그 타격에 적이 죽었는지. 히트스톱이 쓴다.
## 콤보 연속이 강화 단계에 들어섰다(연속 수, 단계).
signal combo_boosted(chain: int, level: int)
## 스킬을 이어 쓴 연속 수가 바뀌었다(HUD용). count = 지금 스킬이 나가는 개수(강화 아님 = 1), hold_time = 이어 쓸 수 있는 시간(초).
signal combo_chain_changed(chain: int, count: int, hold_time: float)
signal hit_landed(strength: int, killed: bool)
## 플레이어 공격(평타 포함)이 적을 맞혔다. 맞은 적마다 보낸다(HUD HIT 수).
signal enemy_hit_landed
## 스킬 칸 구성이 정해지거나 바뀌었다(빈 칸은 null). RunManager가 보내고 Player·HUD가 받는다.
signal skill_slots_changed(skills: Array[SkillData])
## 스킬 칸 index의 스킬을 썼다. 남은 쿨타임은 받는 쪽이 센다(매 프레임 알리지 않는다).
signal skill_used(index: int, cooldown: float)
## 회피를 썼다(HUD 쿨타임 표시용).
signal dodge_used(cooldown: float)
## 회피 무적 중 맞을 뻔한 공격을 피했다(완벽 회피, 회피 한 번에 한 번).
signal perfect_dodge(at: Vector2)
## 다음 단계(웨이브)가 시작돼 스킬·회피 쿨타임을 모두 초기화했다.
signal cooldowns_reset
## 순서 콤보를 skill로 맞혀, 그 스킬을 뺀 나머지 스킬의 쿨타임이 각자 전체 쿨타임의 ratio만큼 줄었다.
signal cooldowns_cut(ratio: float, skill: SkillData)
## 지팡이 집중: 쌓인 횟수, 다음 타격에 붙는 보너스(0.14 = +14%), 이 시간(초) 안에 못 맞히면 초기화.
signal focus_changed(count: int, bonus: float, hold_time: float)
## 이번 판에 지금까지 쌓인 보상 재화(승리 보너스 제외). 처치·웨이브 시작마다 알린다.
signal reward_changed(amount: int)
## 바닥 아이템을 주웠다(웨이브가 끝나 자동으로 주운 것 포함). RunManager가 이번 판 드랍에 넣고, 판이 끝나면 보관함으로 간다.
signal loot_picked(item: Resource)
## 이번 판에 주운 드랍이 바뀌었다(주움, 판 시작). items = SkillData·ElementData. HUD가 개수를 보인다.
signal bag_changed(items: Array)
## 속성 반응이 터졌다(이름, 자리, 글자 색). 반응 이름 글자를 띄운다.
signal reaction_triggered(reaction_name: String, at: Vector2, color: Color)
## 속성 반응이 터졌다(반응 이름 번역 키). 업적이 본 반응 종류를 센다.
signal reaction_seen(reaction_id: String)
## 바닥 반응이 일어났다. 적이 기둥·벽에 세게 박혔다. 플레이어가 평타를 썼다. (의뢰가 센다)
signal ground_reacted
signal enemy_slammed
signal basic_attack_used
## 의뢰 진행이 바뀌었다(단계가 시작될 때도 보낸다). quest가 null이면 이번 판은 의뢰 없음.
signal quest_progressed(quest: QuestData, count: int, done: bool)
## 세이브 파일을 쓰지 못했다(디스크 꽉 참, 권한 없음 등). 화면 알림용.
signal save_failed
