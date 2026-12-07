# 진행 기록

## 현재 상태 (항상 최신으로 갱신)

- **다른 PC에서 이어 할 때 먼저 읽기(2026-12-07)**: 이 파일 "현재 상태"와 CLAUDE.md가 전부다. Claude의 자동 메모리(`~/.claude/projects/.../memory`)는 PC마다 따로라 넘어가지 않으므로, 지켜야 할 작업 방식은 아래 "작업 방식"에 다 적어 둔다. 작업 트리는 커밋·푸시돼 있어야 넘어간다(커밋은 사용자). `D:\godot4-project\_assets_in`(Quaternius 3D CC0 캐릭터·애니메이션)은 저장소 밖이라 다른 PC엔 없음 — 지금은 안 씀.
- 시점(2026-12-07 사용자 결정): 탑다운 유지, 지금 작업은 지우지 않는다. 점프·띄우기 스킬까지 해 보고 그래도 "옆에서 봐야 멋있다"면 새 브랜치에서 벨트스크롤 시제품(2~3일)으로 비교. 그래도 캐릭터 동작이 밋밋하면 `_assets_in` 3D 모델을 2D 그림으로 찍는 방법 검토. 이유는 기록 2026-12-07.
- 단계(2026-12-07): 3~6주 차 핵심 시스템 끝, 7~9주 차 성장·겉모습 진행 중. GUT 113개 통과.
  - 있는 것: 이동·회피·평타·스킬 5칸(Q/W/E/R/F) + 순서 콤보·속성 상성, 스킬 11개(근접 6·원거리 4·막기), 상태 효과 4종(출혈·빙결·화상·감전), 레벨업·칸 교체, 웨이브 7개(일반 6 + 보스, 엘리트), 결과·메인 화면, 세이브 v4(재화·무기 강화 5단계·스킬 해금·설정), 일시정지(Esc), 설정 화면, 타격·사망 이펙트(EffectPool), 무기 강화 겉모습, 효과음(Kenney CC0), 콤보 연출(흔들림·히트스톱·배율 글자·N 콤보·화면 번쩍), HIT 수, 대미지 숫자.
  - 스킬 이펙트(2026-12-07, 사용자 확인 끝): 베기 빛 번짐, 속성별 — 불(초승달 불길 셰이더 `flame_slash.gdshader` + 휘두름 불티 + 불 폭발 + 화상), 얼음(관통 검기 `frost_wave.tscn` + 서리 연기 + 빙결 서리 가루), 번개(마법탄 번개 `LightningArcs` + 번개 타격 + 감전 0.6초 경직). 구조: `SkillData.slash_material`(부채꼴 셰이더) · `swing_particles` · `effect_scene`(타격) · `effects`(상태), 상태 표시는 `StatusMarks`.
  - 시작 칸은 베기 하나(GDD). 나머지 스킬은 레벨업 카드로, 메인 화면에서 재화로 해금. F5 시험 때만 `data/waves/run_default.tres` start_skills를 바꾸고 확인 뒤 되돌린다.
  - 겉모습: 도형 캐릭터·적(외곽선·그림자·깜빡임·흔들림), 칼 모션, 공용 테마(Galmuri 픽셀 폰트·금테), 메인 메뉴 무대, 전투 HUD 패널, 페이드·버튼 소리·등장 연출.
- 다음 할 일(순서, 2026-12-07 사용자 결정. 기능 하나씩 `/feature`로):
  1. (끝) 점프·띄우기·공중 콤보: 2026-12-07 사용자 F5 확인 끝, 시작 칸 되돌림. 벨트스크롤 비교 요청 없음 → 탑다운으로 계속.
  2. 스킬 획득·속성 개편(GDD "미정 항목 → 스킬 획득·속성 개편", 1단계 결정 GDD에 기록): 1단계를 A 속성 분리(끝) → B 드랍·줍기·가방(끝, 2026-12-07, F5 대기) → C 웨이브 사이 장착 화면 + 레벨업 강화만(끝)으로 나눔. 1단계 끝. 속성 조합(전투 반응) 불·물·번개 3개 끝(2026-12-07, F5 대기). enemy.gd 분리 + ③ 내 움직임 끝(2026-12-07, F5 대기). ④ UI 반응도 끝(F5 대기). 다음: 다음 할 일 5번(아레나 배경·조명부터). 먼저 속성 분리(스킬에서 속성을 떼어 바꿔 끼우기) + 스킬 드랍 → 속성 조합(전투 반응, 예: 물 + 바람 = 얼음) → 스킬 조합(스킬 + 스킬 → 새 스킬)·룬 합성·속성 5개(바람·땅)는 데모 이후. 스킬 조합과 속성 조합은 둘 다 하기로 사용자 결정(2026-12-07), 지금 당장은 아님.
  3. (끝, F5 대기) ③ 내 움직임: 회피 잔상, 달릴 때 발밑 먼지, 공격 때 몸이 앞으로 살짝 나감(player_motion_fx.gd).
  4. (끝, F5 대기) ④ UI 반응: 버튼 눌림(ButtonFeel autoload), 레벨업 번쩍임 + 빛줄기(LightRays), 결과 화면 숫자 세기.
  5. 그다음: 아레나 배경·조명(바닥 타일 무늬·벽·기둥·횃불·비네트) → 무기 강화 개편(+10, 실패·하락, 적 강함 무기와 같은 비율) → 지인 테스트 → 배포 준비.
  6. F5 확인 모음 결과가 오면 그 수정이 최우선(웨이브 숫자는 .tres만 고침).
  - 카메라 줌은 안 함(아레나 = 화면 크기라 줌하면 적이 화면 밖에서 생김).
  - 아직 모르는 것: 아레나 스크린샷(`shot.sh res://scenes/arena/arena.tscn`)이 종료 때 가끔 `ERROR: 2 resources still in use at exit`로 실패(3번 중 2번, 메뉴는 안 남, --verbose면 안 남). StatusMarks 원인 아님 확인. 오늘 이전 커밋에서도 나는지는 못 봄(임시 worktree 비교가 거절됨). 게임 동작엔 영향 없어 보임(추측).
- 코드 점검 결과(2026-12-04, 저장소 전체 점검. 꼭 고칠 버그는 없음). 다음 기능 전에 1·2를 먼저 하길 추천:
  - [x] 1. (2026-12-04 `tests/test_save_manager.gd` 5개) 세이브 파일 안전장치 테스트 추가: `tests/test_save_manager.gd`(임시 save_path). ① 깨진 JSON → .bad 생기고 기본값 ② 본 파일 없이 .tmp만 → .tmp 읽음 ③ 저장 실패(`_save_blocked = true`) 시 try_unlock_skill·try_upgrade_weapon이 재화를 되돌림. 지금은 임시 테스트로만 확인했고 남은 테스트가 없음(`autoload/save_manager.gd:16-53`).
  - [x] 2. (2026-12-04 `tests/test_run_flow.gd`) 판 진행 흐름 테스트 추가: 아레나를 띄워 시간 제한 짧은 웨이브를 시간 초과시킨 뒤 남은 적을 다 잡으면 wave_cleared가 한 번만 오는지(남은 적 이어 붙이기·소환 수 세기, `scenes/arena/arena.gd:64-105`, `autoload/run_manager.gd`). 깨지면 끝나지 않는 판이 됨.
  - [x] 3. (2026-12-04) 죽은 적에게 콤보 연출 막기: Enemy에 `is_dead()`, `SkillCaster._hit_enemy` 맨 위에서 죽었으면 return. 같은 프레임에 죽은 적을 폭발이 또 잡으면 콤보 글자·히트스톱·HIT 수가 한 번 더 나옴. 3줄.
  - [x] 4. (2026-12-04) 오래된 적 투사체의 막힘 표시: 쏜 적이 죽고 풀에서 새 적으로 재사용된 뒤 옛 투사체를 막으면 새 적에 막힘(×2)이 붙음. Enemy reset에서 spawn_id += 1, 투사체가 발사 때 저장해 다르면 source = null(`scenes/projectiles/projectile.gd:95-97`). 4줄.
  - [x] 5. (2026-12-04 `scenes/arena/node_pool.gd`) 풀 3개 중복 정리: enemy_pool·projectile_pool·effect_pool의 `_idle`·`_park`·PREDELETE를 NodePool 하나로, 각자 acquire만 남김. 약 -40줄. 지금 동작 문제는 없음.
  - 점검에서 훑어보기만 한 것: main_menu·level_up_screen·hud 앞부분, enemy_attacker, mouse_mover, weapon_visual. F5 실행은 안 함.
- 작업 방식(사용자 결정): **답변 끝마다 "📋 F5 확인 대기" 목록(아직 [ ]인 항목, 없으면 없음)을 보여 준다(사용자가 그만하라고 할 때까지). 단, 사용자가 `!`로 git 등 명령만 실행한 턴에는 한 줄만 답하고 F5 목록은 생략(토큰 절약).** 기능마다 F5 확인을 기다리지 않는다. 끝날 때 확인 항목을 아래 "F5 확인 모음"에 추가한다. 계획 승인은 계속 받고, 커밋·푸시는 사용자가 한다. 사용자가 F5로 확인할 스킬이 있으면 시작 칸에 넣어 바로 쓸 수 있게 해 달라고 할 수 있음.
  - 한국어로만 답한다(한자·일본어 섞지 않음). 확인 안 한 원인은 "추측이에요"라고 말한다. 확인할 것은 사용자가 F5(메인 씬)로 바로 볼 수 있게 하고, 어느 탭·씬인지 추측하지 않는다(2026-12-06 3D 회색 화면 사건). 렌더러·드라이버를 바꾸면 에디터 재시작이 필요하다고 미리 알리고, 위치를 모르는 에디터 UI 토글은 권하지 않는다.
  - 커밋 메시지는 제안만 하고, 커밋에서 빼야 할 파일(예: 시험용 start_skills)이 있으면 같이 알린다.
  - 하네스 모델(2026-12-07): `/verify`·`/test` Haiku, `/log` Sonnet, `godot-docs` Sonnet, `godot-reviewer` Sonnet, `/feature` 등 구현은 메인 모델(`/model`). 각 파일 frontmatter `model:`.
  - 이펙트 확인 요령: 정지 스크린샷은 임시 씬(`res://_fxshot.tscn` + `.gd`, 바닥색 0.12로 깔고 스킬·상태를 직접 호출)으로 찍고 끝나면 지운다. Polygon2D 셰이더는 텍스처 없으면 UV가 안 와서 VERTEX ÷ radius를 쓰고, modulate가 셰이더 뒤에 또 곱해지니 COLOR.a를 곱하지 않는다. 큰 파티클은 둥근 GradientTexture2D를 씌워야 네모로 안 보인다.
- 파일 크기 주의: skill_effects.gd 307줄(300 넘음 → 다음에 손댈 때 분리 물어보기, 제안: 손 모션을 hand_motion.gd로), enemy.gd 약 237줄(애니메이션은 enemy_animator.gd), player.gd 275줄(연출은 player_motion_fx.gd), player.gd 약 268줄, skill_caster.gd 약 226줄, run_manager.gd 282줄(다음에 크게 손대면 정비·드랍 부분 분리 먼저), hud.gd 193줄.
  - 조작 확정(2026-12-03): 좌클릭 이동 + 우클릭 회피 + Space 평타(누르면 연속) + Q/W/E/R/F 스킬 5칸. 평타는 콤보 무관 유지. WASD 삭제. 평타·스킬 쓰면 제자리 정지, 벽에 막히면 정지
- 사람이 할 일: PC를 옮기기 전에 커밋·푸시, 새 PC에서는 pull 뒤 에디터를 열어 임포트가 끝나면 F5. 프로젝트 설정에서 `Viewport Width/Height`(640×360)는 절대 바꾸지 않는다(2026-12-07에 지워져 화면이 틀어진 적 있음). 창 크기는 `Window Width/Height Override`(고급 설정)만. Mac에서 arena.tscn을 에디터로 열어 둔 상태면 저장하지 말고 다시 열기(옮겨진 벽이 다시 저장되지 않게). 새 PC 설정(CLAUDE.md 개발 환경(Windows·macOS): godot.exe를 Windows PATH에, mattpocock-skills 플러그인. 선택: token-optimizer·ponytail·ui-ux-pro-max·frontend-design·caveman 플러그인), 커밋 이메일 noreply로 변경, `.claude/settings.json` allow에 `Bash(.claude/shot.sh:*)` 추가
- F5 확인 모음(사용자가 나중에 한 번에 확인, 2026-12-04 결정). 아래 8개는 2026-12-04 사용자 확인: 버그 없음. 새 항목은 이 아래에 [ ]로 추가:
  - [x] 내려찍기: 0.15초 들어 올림이 묵직한지, 번쩍임이 보이는지
  - [x] 스킬 그림 분리 뒤 베기·회전·막기·마법탄 폭발이 전과 같은지
  - [x] 상태 효과: 출혈 번쩍임, 발밑 원 크기·색, 빙결 40% 체감, 빙결 → 내려찍기 콤보
  - [x] 일시정지: Esc 열고 닫기, 멈춘 동안 쿨타임·적 정지, 레벨업 중 Esc 무시, 다시 하기·메인으로 화면 이동
  - [x] 웨이브 7개: 웨이브별 난이도, 120초 제한, 엘리트 위협감, 보스 도착 때 레벨·스킬
  - [x] 타격·사망 이펙트: 불꽃·폭발 크기와 양, 콤보 초록 불꽃이 구분되는지, 적이 많을 때 지저분하지 않은지
  - [x] 콤보 숫자·HIT 수: 글자 크기·색(×1.5 초록, ×2 이상 금색, 감소 빨강), 툭 튀는 느낌, "N 콤보" 위치·끊기는 시간, 여러 적 동시 타격 시 글자 겹침
  - [x] 콤보 연출: 콤보 흔들림·히트스톱 세기(×1.5, ×2, ×3), 피격 흔들림이 과하지 않은지, 회전 베기로 여럿 맞힐 때 끊김 느낌
  - [x] 설정 화면(2026-12-04 사용자 확인): 메인·일시정지에서 열기, 흔들림·히트스톱 끄면 실제로 안 나는지, 전체 화면 전환, 음량 슬라이더(소리는 아직 없음), 껐다 켜도 설정 유지, 일시정지 중 설정 창에서 Esc 한 번 = 설정만 닫힘
  - [x] 무기 강화 겉모습(2026-12-04 사용자 확인): 칼 모양·크기가 캐릭터와 어울리는지, 단계별(0~5) 차이가 잘 보이는지(메인에서 강화 후 시작), 빛 띠 속도, 궤적 그라데이션, 타격 불꽃·금색 폭발 양(큰 웨이브에서 프레임 떨어지는지)
  - [x] 효과음(2026-12-04 사용자 확인: 소리·음량 동작. 소리가 너무 비슷하다 → 스킬·적별 소리로 이어서): 소리 크기(음량 80%에서 너무 크거나 작지 않은지), 휘두름·타격·사망이 많은 적에서 시끄럽지 않은지, 콤보 소리가 배율마다 높아지는지, 레벨업·웨이브 시작·승리·패배 소리, 설정 음량 슬라이더·0이면 무음, 귀에 거슬리는 소리 있으면 이름 알려 주기(library.tres 값만 고침)
  - [x] 스킬·적별 효과음(2026-12-04 사용자 확인: 다 다름. 너무 옛날 게임 소리 같다): 스킬마다 소리가 구분되는지(평타·베기 칼 / 찌르기·단검 / 불 베기 / 회전 / 돌진 / 내려찍기는 내려칠 때 / 검기 / 마법탄), 막기 성공 "깡", 탱크·보스 사망 소리, 겹친 소리가 찌그러지지 않는지, 거슬리는 소리 이름
  - [x] 효과음 파일(Kenney)(2026-12-04 사용자 확인: 잘 남. 중복 소리 있음 → 나중에 정리): 소리마다 어울리는지(특히 휘두름=칼 뽑는 소리, 찌르기·돌진·회피=천 소리, 불 베기=폭발음, 회전=역장음, 검기·마법탄=레이저), 음량 균형(파일 소리 70%), 거슬리거나 안 어울리는 소리 이름 알려 주기(팩 안 다른 파일로 교체)
  - [x] HIT 수 + 평타 소리(2026-12-04 사용자 확인, COMBO 영어 통일까지): 평타·스킬로 연속 타격 시 오른쪽 위 "N HIT"(2부터)가 오르고 2초 쉬면 사라지는지, "N 콤보"와 겹치지 않는지, 평타 소리(천 휙 + 가벼운 타격)가 베기(칼 뽑는 소리 + 베는 소리)와 구분되는지
  - [x] 스킬 칸 이름·태그(2026-12-04 사용자 확인, 두 줄 이름·창 1280×720 포함): 칸 밑 이름이 읽히는지(7px), 칸 안 태그 글자(베·찌·불·번·돌 등)가 쿨타임 숫자와 겹쳐 거슬리지 않는지, 레벨업으로 칸이 바뀌면 같이 바뀌는지
  - [x] 캐릭터·적 모양(2026-12-04 사용자 확인 → 칼이 실제로 움직여야, 애니메이션 느낌 부족 → 다음 작업): 플레이어(후드·얼굴·스카프·눈이 조준 방향 봄)·돌격형 5색·엘리트·탱크·사수·보스가 구분되는지, 외곽선 굵기, 눈 깜빡임, 피격 번쩍임이 몸 전체에 나는지, 공격 준비 부풀기, 빙결 시 색이 몸통에만 드는지(눈·뿔은 안 물듦 — 거슬리면 고침), 크기가 판정과 어울리는지
  - [x] 칼 모션: 평소 칼이 옆으로 내려 든 자세, 조준선(흐린 실선)이 방향 표시, 평타·베기 칠 때마다 좌우 번갈아 휘두름, 찌르기·투척 단검은 뒤로 당겼다 찌름, 회전 베기 한 바퀴 후 바로 평소 자세, 내려찍기 들었다 내리침, 막기 자세, 회피 중 끊겨도 칼이 이상한 각도로 안 남는지. 속도·각도 손맛
  - [x] 살아 있는 느낌: 적이 이동할 때 통통 튐(그림자는 바닥), 스카프 꼬리·보스 망토 흔들림, 사수 조각 떠다님
  - [x] UI 테마 + 메인 메뉴: 픽셀 폰트가 선명한지(번지거나 들쭉날쭉하지 않은지), 버튼 마우스 올림·누름·키보드 선택 모양, 제목이 떠 있는 움직임, 불티, 바닥 캐릭터 숨쉬기·깜빡임, 무기 강화·스킬 해금 버튼 동작, 설정 화면 슬라이더·체크박스가 새 테마로 괜찮은지, 전투 HUD 글자가 읽히는지(정리는 2단계)
  - [x] UI 2단계 전투 화면: 왼쪽 위 체력·경험치 패널(체력 숫자, Lv), 웨이브 패널, 보스 바·이름, HIT·COMBO 굵은 글씨, 스킬 칸(테두리·키·태그·쿨타임 숫자·두 줄 이름이 안 잘리는지), 레벨업 카드(색 띠·머리글·태그, 마우스·키보드로 고르면 커짐, 칸이 다 찼을 때 교체 칸 고르기·취소), 일시정지·결과 화면 패널
  - [x] UI 3단계 손맛(동작 확인, "밋밋하다"): 메뉴↔전투↔결과 전환 페이드(버튼 연타·Esc에도 한 번만), 버튼 마우스 올림·키보드 선택 "틱"·누름 "딸깍"(크기·너무 잦지 않은지, 메뉴 처음 열 때 틱 한 번 나는 건 괜찮은지), 레벨업 제목 내려오기·카드 차례로 튀어나오기, 일시정지·결과 패널 커지며 나타나기, 맞을 때 체력 바 흰 잔상
  - [x] ① 때리는 손맛: 대미지 숫자(흰색·콤보 금색 크게·감소 작은 빨강, 튀어 올라 떨어지는 궤적, 많을 때 지저분하지 않은지), 평타·스킬마다 작은 흔들림·히트스톱(평타 연타 때 끊김·어지러움 없는지), 적 찌그러짐(탱 튕김), 커진 타격 불꽃·사망 터짐·하얀 원 번쩍, 설정에서 흔들림·히트스톱 끄면 새 반응도 꺼지는지
  - [x] 아래 벽(Mac 에디터에서 옮겨졌던 것)이 제자리인지
  - [x] ② 스킬 이펙트(2026-12-07 사용자 확인): 베기·회전 베기 부채꼴이 날 끝으로 갈수록 밝고 흰 빛 선이 보이는지(뿌옇거나 너무 밝지 않은지), 불 베기 불티(위로 솟음)·관통 검기 얼음 조각·마법탄 전기 불꽃이 구분되는지, 적이 많을 때 지저분하지 않은지, 콤보 ×1.5 이상 화면 번쩍(눈 아프지 않은지, 설정 흔들림 끄면 꺼지는지), 콤보 글자 크기(12~24px). 시험용 시작 칸(2026-12-07): Q 불 베기·W 마법탄·E 관통 검기·R 찌르기·F 회전 베기(`data/waves/run_default.tres` start_skills) — 확인 뒤 베기 하나로 되돌림
  - [x] 불 스킬 화려하게(2026-12-07 사용자 확인 → "불꽃이 더 화려하면 좋겠다")(Q 불 베기): 베기가 불길처럼 날름거리며 흐르는지(너무 하얗거나 탁하지 않은지, 속도), 맞은 적 머리 위 불꽃·주황빛이 3초 동안 보이는지, 화상 틱 대미지 숫자가 거슬리지 않은지, 적이 많을 때 불꽃이 지저분하지 않은지. 값: `fire_slash.tres` 재질 파라미터(intensity·edge_jag·speed), `burn.tres`(시간·대미지), StatusMarks 불꽃 @export
  - [x] 불 더 화려하게 + 불꽃 모양(2026-12-07 사용자 확인: 좋음)(초승달 불 띠·불 혀, 2026-12-07)(Q 불 베기): 부채꼴처럼 안 보이고 불 같은지, 불길이 판정 밖으로 치솟는 크기(너무 커서 판정과 헷갈리지 않는지), 휘두를 때 불티, 맞은 자리 불덩이·연기, 타는 적 불꽃(하얗게 타지 않는지), 적 많을 때 프레임·지저분함. 값: SkillEffects material_draw_scale, fire_embers/fire_hit.tscn, StatusMarks burn_flame_*
  - [x] 얼음·번개 + 감전(2026-12-07 사용자 확인: 괜찮음)(E 관통 검기, W 마법탄): 얼음 검기(결정 칼날·서리 꼬리)·얼음 타격(파편·서리 연기)·빙결된 적 서리 가루, 마법탄(빛·작은 번개·전기 꼬리)·번개 타격 줄기, 감전된 적이 0.6초 멈추고 노란빛·번개 줄기, 돌진 중 감전되면 멈추고 대미지 안 주는지, 보스가 연속 경직으로 너무 쉬워지지 않는지(shock.tres duration)
  - [x] 점프·띄우기·공중 콤보(2026-12-07 사용자 확인)(시작 칸 Q 베기, W 띄우기, E 도약 베기, R 내려찍기, F 회전 — 시험용, 확인 뒤 베기 하나로 되돌림): W로 적이 약 1초 떠올랐다 떨어지는지(그림자는 바닥, 뜬 동안 멈춤), E로 커서 쪽 뛰어올라 착지 때 원형 충격파·먼지·주변 대미지, W → E 공중 콤보 배율(공중 ×1.3, 도약이면 ×1.5 더), 도약 중 우클릭 회피로 끊겨도 몸·칼이 제자리, 점프 높이·체공 손맛. 보스도 떠야 하는지(너무 쉬우면 "공중 면역" 규칙 추가). 마지막으로 이 방향이면 탑다운 유지로 충분한지 판단
  - [x] 띄우기 보완 + 클리어 지연(2026-12-07 사용자 확인)(2026-12-07 F5 피드백 "떴는지 애매", "마지막 몹이 사라지기 전에 선택 창"): 띄운 적이 30px 높이 + 살짝 기울고 그림자가 좁고 옅어져 한눈에 떠 보이는지, 마지막 적이 사라진 뒤(0.5초) 선택·결과 창이 뜨는지(Arena clear_delay)
  - [x] 속성 분리 A(회귀 확인, 2026-12-07, 사용자 확인): 불 베기(불꽃·불티·화상), 마법탄(번개·감전), 관통 검기(얼음 그림·빙결)가 전과 같이 보이고 동작하는지, 레벨업 카드·칸 바·메인 화면 해금 목록에 속성 태그(불·번개·물)가 보이는지. 바뀐 점: 관통 검기가 이제 "물" 속성이라 불 적에게 강하고 번개 적에게 약함
  - [x] B 드랍·줍기·가방(2026-12-07, 사용자 확인: 잘 됨. 피드백 "마지막 몹 뒤 아이템이 남아도 다음 창이 뜸", "먹은 아이템 확인할 곳") 시험용으로 일반 적 드랍 50%(`resources/enemy_data.gd` drop_chance 기본값, 확인 뒤 0.05로 되돌림), 엘리트는 반드시. 적이 죽은 자리에 룬(불 주황·물 하늘·번개 노랑 마름모) 또는 스킬(네모)이 떨어져 둥실거리는지, 밟으면 "불 룬 획득!"·"찌르기 획득!" 글자가 떠오르는지, 웨이브가 끝날 때 남은 것이 자동으로 주워지는지(글자가 뜸), 레벨업 카드에 불 베기가 더 안 나오고 이름이 "번개 마법탄"·"물 관통 검기"로 보이는지. 가방에 든 것을 끼우는 건 C에서
  - [x] 클리어 때 아이템 빨아들이기 + HUD 가방 칸(2026-12-07, 사용자 확인: 잘 됨. 드랍률 0.05로 되돌림): 마지막 적을 잡았을 때 바닥에 남은 아이템이 하나씩 플레이어에게 빨려 와 "획득!" 글자가 뜬 뒤에 레벨업·다음 창이 뜨는지(남은 게 없으면 바로), 빨려 오는 중 Esc로 멈춰도 창이 먼저 안 뜨는지, 스킬 칸 바 오른쪽 "가방" 칸 숫자가 주울 때마다 늘며 톡 튀는지. 시간은 Arena clear_delay·pickup_fly_stagger·pickup_settle_time, Pickup fly_time
  - [x] C 정비 화면 + 레벨업 강화만(2026-12-07, 사용자 확인, start_bag 비움, 시험용 시작 가방: 불 룬·물 룬·회전 베기 — `run_default.tres` start_bag, 확인 뒤 비움): 웨이브 1 클리어 뒤 (레벨업이 있으면 강화 카드만 나오고 새 스킬 카드는 없음) "정비" 화면이 뜨는지, 가방 아이템을 누르면 금테, 칸을 누르면 끼워지고(베기 + 불 룬 = 불 베기) 원래 룬·스킬은 가방으로 돌아오는지, 빈 칸에 룬을 누르면 안내 글자, "다음 웨이브"를 누르면 바뀐 칸으로 싸우는지(불 베기 불꽃·화상), HUD 가방 숫자가 맞는지. 가방이 비면 정비 화면 없이 넘어가는지. 레벨업이 강화만이라 스킬이 너무 적게 모이는지(드랍률·룬:스킬 비율 조정 필요?)
  - [x] 속성 반응(2026-12-07, 사용자 확인: 잘 나옴, 시작 칸 되돌림, 시험용 시작 칸 Q 베기 · W 불 베기 · E 물 관통 검기 · R 번개 마법탄, 확인 뒤 베기 하나로): W로 불붙인 적에 E → "증기 폭발!" 흰 증기 + 주변 적 대미지 + 화상 꺼짐, E로 빙결된 적에 R → "감전 확산!" 주변 적도 감전(번개 이펙트), E로 빙결된 적에 W → "융해!" 큰 대미지(×2) + 빙결 꺼짐. 글자 크기·색·위치, 주변 범위(40·50px), 대미지 비율 0.8이 적당한지
  - [x] enemy.gd 분리(EnemyAnimator) + ③ 내 움직임(2026-12-07, 사용자 확인: 괜찮음): 적 피격 번쩍임·흔들림·사망 축소·걷기 통통이 전과 같은지(풀에서 다시 나온 적 포함). 우클릭 회피 때 파란 잔상 3~4개가 남았다 사라지는지, 걸을 때 발밑에 작은 먼지가 나는지(너무 많거나 적은지), Space·스킬 때 몸이 조준 쪽으로 살짝 나갔다 오는지(도약 스킬은 그대로 뜨는지). 수치는 Player/MotionFx @export
  - [ ] ④ UI 반응(2026-12-07): 모든 버튼(메뉴·일시정지·결과·레벨업 카드·정비)을 누르면 쏙 들어갔다 튕겨 나오는지(레벨업 카드는 마우스를 올린 크기로 돌아오는지), 레벨업 화면이 뜰 때 하얗게 번쩍이고 제목 뒤에 금빛 빛줄기가 천천히 도는지(너무 밝거나 어지러운지), 결과 화면 웨이브·처치·레벨·재화가 0부터 세어 올라가는지. 수치는 ButtonFeel·Rays·LevelUpScreen·ResultScreen @export
- 나중에 할 일:
  - [ ] 조준선이 끊겨 보이면 `_process`로 이동 (2단계)
  - [x] 플레이어 노드 구조 정리 (`Visual`/`WeaponPivot`, 걷기 bob) — 2026-12-03
  - [x] 피격 `hit_flash` + 넉백 + 흔들림 — 2단계에서 완료
  - [x] 클래스 캐시 갱신: `.claude/refresh-classes.sh`(verify/test가 부름)
  - [ ] 플레이어 체력·적 접촉 대미지 (`contact_damage`는 데이터만 있음)
  - [x] 적 오브젝트 풀 — 2026-12-03 (투사체·이펙트 풀은 생길 때)
  - [ ] 테스트가 많아지면 Stop hook에서 test 제외, `/test`로만 실행
  - [x] 무기 강화 겉모습 화려하게 — 2026-12-04
  - [ ] 배포 시 `addons/gut/`, `tests/`, `.claude/` 제외 (12주)

---

## 기록

형식: 날짜 / 한 일 / 다음 할 일 / 막힌 점. 새 기록은 맨 아래에 추가한다.

## 2026-12-03
- 한 일: 하네스 구축 (폴더 구조, autoload 껍데기 3개, Resource 클래스 4개, `.claude/` 설정·명령·Stop hook, 문서 템플릿). GDD.md를 `docs/`로 이동. godot 래퍼(`~/bin/godot`) 추가.
- 다음 할 일: 회색 박스 1단계 (플레이어 이동 + 마우스 조준 + 빈 아레나). Input Map 액션(`move_*`, `attack`, `dodge`, `pause`) 등록 필요.
- 막힌 점: 프로젝트가 git 저장소가 아님(`git init` 필요). main scene이 없어 `godot --headless --quit`은 실패하므로 `.claude/verify.sh`(전체 .gd 파싱 검사)로 대체.

## 2026-12-03 (설계 점검)
- 한 일: grill-me로 GDD 미정 항목과 전투 설계 15개 결정을 확정해 `docs/GDD.md`(확정 사항 표, 재미 검증 기준)와 `CLAUDE.md`(전투 규칙, GUT 확정)에 반영. project.godot에 Input Map 7개, 640x360 + integer scale, Nearest 필터, 충돌 레이어 이름 5개 추가. 첫 커밋 후 push.
- 다음 할 일: 회색 박스 1단계 (플레이어 이동 + 마우스 조준 + 빈 아레나).
- 막힌 점: 없음. 확인 필요: 재미 검증 기준 ③을 2주 차 기준(고정 3타 콤보)으로 조정함, 선택 화면을 웨이브 사이로 통일함.

## 2026-12-03 (회색 박스 1단계)
- 한 일: 플레이어(`scenes/player/`, 사각형 + 조준선 `Line2D`, `move_*` 이동), 빈 아레나(`scenes/arena/`, 벽 4개), main scene 등록. 헤드리스에서 이동/벽 충돌/조준 각도 동작 확인.
- 다음 할 일: 직접 F5로 실행해 체감 확인. 이후 공격 1타(마우스 방향 히트박스)와 적 1종.
- 막힌 점: 없음. 시각 확인(화면 표시)은 아직 사람이 안 봄.

## 2026-12-03 (하네스 점검)
- 한 일: verify.sh를 검증 씬 방식(`.claude/verify/verify_all.tscn`)으로 교체 — autoload 참조 거짓 오류 해결, .tscn/.tres까지 검사. CLAUDE.md에 세션 시작/끝 규칙, 출력 규칙 우선순위, 폴더 구조(addons, docs, .claude) 추가. HARNESS_PROMPT.md를 docs/로 이동(참고용 표시). .gitignore 보강. project.godot 편집은 ask로 설정.
- 다음 할 일: 회색 박스 1단계 화면 확인(집에서). GUT 설치. 커밋 이메일을 noreply로 변경(사용자).
- 막힌 점: 없음.
- 추가: GUT 9.7.1 설치(`addons/gut`, MIT), `.claude/test.sh`와 `/test`, 에이전트 `godot-reviewer`(규칙 리뷰)·`godot-docs`(API 확인), CLAUDE.md에 기능별 작업 흐름 8단계. 리뷰어로 회색 박스 1단계 검토 → 위반 없음.

## 2026-12-03 (하네스 구조 정리: 루프 + 그래프)
- 한 일: 기능 작업을 `/feature` 명령의 그래프(범위 → 계획🧑 → API 확인 → 구현 → 검증 루프 → 리뷰 → 기록 → 사람 확인🧑)로 명시. Stop hook을 verify + GUT test로 확장(실패 시 1회 자동 수정, 재실패 시 사람에게 알림). 첫 버전의 세션별 카운터는 session_id 파싱 버그(답변 본문 속 글자를 잡음)로 실제 hook에서 rm 오류가 나서 제거. git commit/push를 settings.json deny로 금지, CLAUDE.md에 명시.
- 다음 할 일: 회색 박스 1단계 화면 확인(집). 이후 `/feature 회색 박스 2단계`.
- 막힌 점: 없음.

## 2026-12-03 (최종 점검)
- 한 일: 문서 간 불일치 수정(GDD 검증/테스트 문구, HARNESS_PROMPT 참고용 안내, new-skill/new-enemy에 테스트·리뷰·커밋 금지 단계). godot-reviewer의 tools를 공식 형식(`Bash`)으로 수정. Stop hook이 godot 없을 때 막지 않고 알리도록 변경. CLAUDE.md에 새 PC 설정(godot 래퍼, 플러그인) 추가. CREDITS.md에 GUT 기록.
- 다음 할 일: 집 PC에서 godot 래퍼·플러그인 설정 후 회색 박스 1단계 화면 확인. 이후 `/feature 회색 박스 2단계`.
- 막힌 점: 없음.

## 2026-12-03 (코드 애니메이션 우선 규칙)
- 한 일: CLAUDE.md에 "애니메이션 원칙 (그림 최소화)" 섹션 추가(`Visual`/`WeaponPivot` 구조, 동작별 Tween·셰이더 표현, Tween `kill()`, 풀 반환 시 초기화, 적 변형). 기존 "스프라이트 시트는 AnimatedSprite2D" 문장은 "기본은 Sprite2D 한 장, 프레임 애니메이션은 꼭 필요할 때만"으로 수정. 공용 셰이더 `shaders/hit_flash.gdshader`, `shaders/palette_swap.gdshader`(색 4개, 개별 uniform) 추가. `EnemyData`에 `tint`, `palette_colors`, `visual_scale`, `is_elite` 추가. `/new-enemy`에 "기존 적 + 변형 먼저 확인" 단계, `/new-skill`에 `WeaponPivot` Tween 공격 표현, `godot-reviewer` 체크리스트에 애니메이션 4항목 추가. 그림·이펙트도 먼저 Godot 안에서(Polygon2D, Line2D, _draw, 셰이더, CPUParticles2D) 만들고 외부 그림은 묻고 추가하는 규칙 추가.
- 다음 할 일: 회색 박스 2단계에서 플레이어를 `Visual`/`WeaponPivot` 구조로 이전하고 공격 Tween 적용.
- 막힌 점: 헤드리스(더미 렌더러)는 셰이더 문법 오류를 잡지 못함(깨진 셰이더로 시험해서 확인). 셰이더는 에디터에서 화면으로 확인해야 함.

## 2026-12-03 (하네스: 화면 검사, 풀 예외)
- 한 일: `.claude/shot.sh` + `.claude/verify/shot.tscn` 추가 — 실제 렌더러(Compatibility)로 `shaders/` 전체를 컴파일하고 씬 스크린샷을 `.claude/shots/shot.png`(gitignore)에 저장. 깨진 셰이더로 exit 1, 아레나 스크린샷 정상 확인. CLAUDE.md 검증 3단계와 `/feature` 검증 루프에 반영. CLAUDE.md "성능"에 풀 예외(적 1종 한두 마리 시험은 풀 없이, `reset()` 분리), `/new-enemy`에 반영. `/feature` 범위·구현 단계에 범위 분리·애니메이션 원칙 추가.
- 다음 할 일: F5 손맛 확인 → 2단계.
- 막힌 점: `settings.json`에 `Bash(.claude/shot.sh:*)` 허용 추가는 권한 분류기가 거부함 → 사용자가 직접 추가 필요.

## 2026-12-03 (하네스 다이어트)
- 한 일: Stop hook(`stop-verify.sh`)이 게임 파일(.gd/.tscn/.tres/.gdshader)이 안 바뀌었거나 마지막 통과 때와 같으면 Godot을 띄우지 않고 건너뜀(`.claude/.verify_stamp`, gitignore). 깨진 코드는 여전히 exit 2로 막는 것 확인. `/feature` 6 리뷰: 작은 변경(스크립트 1개, 약 20줄 이하, 새 파일·씬 구조 변경 없음)은 리뷰 생략.
- 다음 할 일: `/feature 플레이어 노드 구조 정리: Visual/WeaponPivot 이전, 걷기 bob`
- 막힌 점: 없음.

## 2026-12-03 (플레이어 노드 구조 정리)
- 한 일: `player.tscn`에서 `Body`를 `Visual`(Node2D) 아래로, `AimLine`을 `WeaponPivot`(Node2D) 아래로 이동. `player.gd`에서 조준은 `WeaponPivot` 회전, 걷기 bob은 이동 시작/정지 때만 `Visual`에 반복 Tween(위로 stretch, 아래로 squash)을 걸고 정지 시 `kill()` 후 복귀. `bob_height`, `bob_half_time`, `squash_amount`는 `@export`. verify/test/shot 통과, 헤드리스로 Visual만 흔들리고 정지 시 원위치 확인. godot-reviewer 위반 없음.
- 다음 할 일: 회색 박스 2단계(공격 1타, 적 1종, 대미지). 피격 연출 넣을 때 `_kill_visual_tween()`을 공용으로 써서 bob 복귀 Tween과 겹치지 않게 한다.
- 막힌 점: 없음. 벽에 대고 키를 누르면 입력 기준이라 bob이 계속됨(회색 박스에선 허용).

## 2026-12-03 (회색 박스 2단계)
- 한 일: `scripts/damage_calc.gd`(근접/원거리 공용 순수 함수, 반올림·최소 1) + `tests/test_damage_calc.gd`(6개). `SkillData`에 `motion_time`, `knockback`. 데이터 `default.tres`(base 10), `slash.tres`(area 20, motion 0.3, knockback 150), `charger.tres`(hp 30, speed 40, 빨강). 플레이어: `WeaponPivot` 아래 `Hitbox`(Area2D, 크기는 skill.area)와 코드로 그린 `SlashEffect` 부채꼴, `attack` 시 겹친 `Enemy`에 대미지·넉백, 베기 Tween. 적(`scenes/enemies/enemy.*`): `Visual/Body` + `hit_flash`(local_to_scene), tint·visual_scale 적용, 추적, 피격 번쩍임·넉백·흔들림, 사망 시 `Events.enemy_died` 후 축소·queue_free(풀 예외, `reset()` 분리). 아레나가 `test_enemy`로 1마리 생성(재등장 없음). 리뷰 반영: `swing_time_ratio` @export, null assert.
- 검증: verify/test(8개)/shot 통과. 임시 통합 시험으로 10 대미지×3타 사망·enemy_died·해제 확인. 스크린샷으로 tint 위에서도 순수 흰색 번쩍임 확인.
- 다음 할 일: F5 손맛 확인 → 고정 3타 콤보 + 타이밍 보너스.
- 막힌 점: 새 class_name은 `godot --headless --import` 전까지 verify가 "Could not find type" 거짓 실패. 헤드리스 마우스는 (0,0)이라 조준 시험 시 aim_angle 방향에 적을 둬야 함.

## 2026-12-03 (하네스: 클래스 캐시 갱신)
- 한 일: 2단계 F5 손맛 확인(적당함). `.claude/refresh-classes.sh` 추가 — 캐시(`.godot/global_script_class_cache.cfg`)보다 새 .gd가 있을 때만 `godot --headless --import`(약 3초). `verify.sh`, `test.sh`가 먼저 부른다. 새 class_name을 추가한 상태에서 verify 통과 확인, 변경 없으면 1초.
- 다음 할 일: 고정 3타 콤보 + 타이밍 보너스.
- 막힌 점: 없음. .gd 삭제만 한 경우엔 import가 안 돌아 캐시에 옛 클래스가 남을 수 있음(해가 생기면 `godot --headless --import` 수동 실행).

## 2026-12-03 (전투 설계 변경)
- 한 일: 고정 3타 콤보 + 타이밍 보너스를 만들다가 설계를 바꿈. 새 구조: 평타(왼클릭, 고정 대미지, 콤보 무관) + 스킬 4칸(Q/E/R/F, 쿨타임) + 스킬 순서 콤보(적별 마지막 맞은 스킬 기준, 제한 시간 안에 이어 맞히면 태그 규칙 표 배율, 예 베기→찌르기 ×1.5 / 찌르기→베기 ×0.7, 스킬은 태그 여러 개). 콤보 슬롯 체인과 타이밍 보너스는 버림. GDD(컨셉, 전투, 확정 사항, 일정, 재미 검증 ③)와 CLAUDE.md(게임 요약, 전투 규칙, 입력) 반영. 3타 콤보 코드는 커밋 전이라 되돌림.
- 다음 할 일: 스킬 1개 + 쿨타임 → 스킬 순서 콤보.
- 막힌 점: 없음.

## 2026-12-03 (전투 설계 grilling)
- 한 일: grilling 23문항으로 전투 설계 확정, GDD 확정 사항(스킬 콤보, 스킬 사용, 태그와 속성, 몬스터 속성, 원거리, 규칙 알려 주기, 레벨업, 2주 차 구성)과 CLAUDE.md 전투 규칙에 반영.
- 다음 할 일: `/feature 스킬 1개 + 쿨타임 (Q 칸)`
- 막힌 점: 상성이 대등해지는 조건은 미정(GDD 미정 항목).

## 2026-12-03 (스킬 1개 + 쿨타임)
- 한 일: Input Map `skill_1`(Q). `SkillData`에 `cooldown`, `effect_color`. `WeaponData.basic_attack`(평타 = 무기 대미지 × 1.0, `basic_attack.tres`). `slash.tres`는 Q 베기(×1.5, area 24, cooldown 2, 하늘색). 플레이어: `skills` 배열(0=Q), 평타와 스킬이 `_use()` 공용, 모션 중 입력 무시, 칸별 쿨타임. 판정을 `Area2D`(`Hitbox` 삭제)에서 `intersect_shape` 즉시 질의로 변경(스킬마다 범위가 달라서). 위 2단계 기록의 `Hitbox`/`attack_skill`은 이제 없음.
- 검증: verify/test/shot 통과. 임시 통합 시험: 평타 10, Q 15, 모션 중·쿨타임 중 입력 무시 확인. godot-reviewer 위반 없음(메모: 회피 추가 시 모션 취소 경로 필요, MAX_HITS 32 상한 주석 추가).
- 다음 할 일: 손맛 확인 → 스킬 순서 콤보(태그 규칙 표, 적별 마지막 스킬 기억, E 찌르기·R 불 베기).
- 막힌 점: 없음. 무기 강화(`upgrade_level`)의 대미지 반영은 7~9주.

## 2026-12-03 (스킬 순서 콤보)
- 한 일: `SkillData.tags`, `ComboRule`/`ComboTable` Resource, `data/skills/combo_table.tres`(베기→찌르기 ×1.5, 찌르기→베기 ×0.7, 3초, 0.5~3.0). `scripts/skill_combo.gd`(sequence_multiplier, final_multiplier) + `tests/test_skill_combo.gd` 8개. E 찌르기(`thrust.tres`), R 불 베기(`fire_slash.tres`, 베기+불), Input Map `skill_2`/`skill_3`. 플레이어 `_hit_enemy`: 적 기억으로 배율 → DamageCalc, 평타는 무관. 적: `last_skill_tags/time`, `remember_skill`, 배율 팝업(숫자/단어 스위치). 아레나: 시험용 적 재등장(스위치, 1초, 웨이브 스포너 때 삭제).
- 검증: verify/test(16개)/shot 통과. 실제 씬 시험: Q 15, 평타 10, E 18(×1.5), R 9(×0.7), 3초 뒤 Q 15. 재등장 확인. 리뷰 반영: 팝업 shortcut 주석(풀링 예정), `popup_offset` @export, 빈 줄 정리.
- 다음 할 일: 손맛 확인 → 몬스터 속성 + 상성. 원거리 때 `_hit_enemy`의 콤보 부분을 투사체와 공용으로 옮긴다.
- 막힌 점: 없음. 시간 기준이 실제 시간(일시정지 생기면 게임 시간으로).

## 2026-12-03 (몬스터 속성 + 상성)
- 한 일: `ComboTable.affinity_rules`(ComboRule 재사용: 공격 태그 → 적 속성), 순환 상성 6줄(물→불·번개→물·불→번개 ×1.5, 반대 ×0.7). `SkillCombo.affinity_multiplier` + 테스트 6개(총 22). `EnemyData.element`. 적 4종(무속성 회색 charger, 불·물·번개 charger — 같은 씬, tint만 다름). 플레이어: 순서 × 상성 → `final_multiplier`. 아레나: `test_enemies` 배열 세로 배치, 같은 종류 재등장. GDD: 상성 값 기록, 대등 조건은 두지 않음(필요하면 강화 구현 때 검토).
- 검증: verify/test/shot 통과. 실제 씬 R 불 베기: 번개 20(×1.5), 물 9(×0.7), 불 13, 무속성 13. 리뷰 위반 없음.
- 다음 할 일: 손맛 확인 → 2주 차 재미 검증 준비(쿨타임 HUD, 플레이어 체력·접촉 대미지 등 남은 것 점검).
- 막힌 점: 없음.

## 2026-12-03 (회피)
- 한 일: 지인 테스트를 10~11주 차로 옮김(GDD 일정, 2주 끝은 혼자 F5 점검). 회피: 이동 방향(서 있으면 마우스 방향)으로 0.18초 360px/s(약 65px), 쿨 1.2초(손맛 확인 후 0.5→1.2, 계속 도망가는 것 방지), 모션 중에도 나가며 모션·베기 이펙트를 끊음, 회피 중 다른 입력 없음, 콤보 기억 유지. 연출은 Visual 납작 + 반투명 Tween, 끝나면 투명도 즉시 복구. 타이머를 `_tick_timers`로 분리. GDD 회피 줄 갱신. 무적은 피격 기능에서.
- 검증: verify/test 통과. 임시 시험: 반투명·납작, 이동+회피 90px, 계속 이동 중 투명도 복구, 평타 모션 취소, 쿨타임 중 재회피 안 됨. 리뷰 위반 없음(0.3 비율 @export로 뺌).
- 다음 할 일: 손맛 확인 → 플레이어 체력 + 적 접촉 대미지 + 회피 무적.
- 막힌 점: 없음.

## 2026-12-03 (플레이어 체력 + 접촉 대미지 + 회피 무적)
- 한 일: 플레이어 `max_hp` 100, `Hurtbox`(Area2D)로 닿은 적 중 가장 큰 `contact_damage`(적 4종 10), 맞으면 0.6초 무적·깜빡임·hit_flash·넉백, 회피 시작 0.2초 무적, 0이면 멈추고 `Events.player_died`. `Events`에 `player_health_changed`/`player_died`, 안 쓰는 `combo_step_triggered` 삭제. `RunManager`: player_died → `run_ended(false)` → 1초 뒤 재시작(shortcut, 결과 화면 전). HUD(`scenes/ui/hud.*`, 체력 바) 아레나에 추가. GDD 체력·회피 줄.
- 검증: verify/test/shot 통과. 임시 시험: 닿으면 90, 무적 중 유지, 닿는 순간 회피 시 0.2초 안 깎임, 0이면 player_died. 버그 수정: 접촉 판정을 회피 입력 뒤로. 리뷰 반영: 첫 체력 알림을 call_deferred(HUD 연결 순서).
- 다음 할 일: 손맛 확인 → 쿨타임 HUD → 웨이브 스포너 + 오브젝트 풀. player.gd 약 290줄이라 다음 기능 전에 체력/피격 부분 분리 검토.
- 막힌 점: 없음.

## 2026-12-03 (player.gd 분리)
- 한 일: 체력·피격을 `scenes/player/player_health.gd`(`PlayerHealth`, Hurtbox Area2D에 붙음)로 분리. 체력, 접촉 판정, 맞은 뒤 무적·깜빡임·번쩍임, Events 알림은 PlayerHealth. Player는 `damaged`/`died` 시그널로 넉백·멈춤만, 회피 무적은 `health.grant_invuln`(깜빡임도 끊음). 접촉 판정 순서는 부모(Player) → 자식(Hurtbox) 처리 순서로 회피 우선 유지. player.gd 290 → 241줄.
- 검증: verify/test 통과. 회귀 시험(닿으면 90, 무적, 사망 신호, 닿는 순간 회피, HUD 첫 값) 분리 전과 같음. 리뷰: 위반 없음, 회피 시 깜빡임 끊기·dodge_invuln_time 그룹 이동 반영. 넉백·사망이 한 프레임 늦게 적용되는 차이는 체감 없어 그대로.
- 다음 할 일: 쿨타임 HUD 확인 → 웨이브 스포너 + 오브젝트 풀.
- 막힌 점: `.tscn`에서 `@export` 노드 참조는 [node] 헤더에 `node_paths=PackedStringArray(...)`가 있어야 연결됨. 없으면 null이고 verify.sh는 못 잡음(실행 중 오류).

## 2026-12-03 (쿨타임 HUD)
- 한 일: 스킬 칸은 4칸(Q/E/R/F)으로 유지(5칸 + 숫자키 검토 후 사용자 결정). Input Map `skill_4`(F). `Events.skill_slots_changed`/`skill_used`(쓸 때 한 번만 알리고 HUD가 스스로 셈). HUD 아래 가운데에 칸 4개를 코드로 생성: 스킬 색 배경, 키 글자(Input Map에서 읽음), 위에서 줄어드는 어두운 막, 남은 초(바뀔 때만 갱신), 빈 칸 회색. 스킬마다 쿨타임은 각 `.tres` cooldown.
- 검증: verify/test/shot 통과. 임시 시험: 4칸, Q/E/R이 각자 쿨로 줄어듦, 글자 3→2→1.0→0.9…→빈칸. 리뷰 반영: 글자 갱신 최적화, 위치·외곽선·소수 기준 @export. HUD가 칸 수를 `Player.SKILL_ACTIONS`에서 읽는 건 단일 기준이라 유지.
- 다음 할 일: 확인 → 웨이브 스포너 + 오브젝트 풀. 쿨타임 감소 강화가 생기면 HUD가 따로 세는 값과 어긋나지 않게 skill_used에 실제 값을 넘긴다.
- 막힌 점: 없음.

## 2026-12-03 (조작 변경 + 스킬 5칸 + 이동 분리)
- 한 일: WASD 이동이 스킬 키와 손가락이 겹쳐 조작을 바꿈. 좌클릭 이동(`move_to`, 누르고 있으면 커서 따라감, 목적지 원) + 우클릭 회피(커서 방향) + Space 평타(누르고 있으면 연속) + Q/W/E/R/F 스킬 5칸(`skill_5` 추가). `move_*` 액션 삭제. 평타·스킬 쓰면 목적지를 지우고 모션 동안 제자리, 벽에 막히면 정지. 접촉 대미지 10 → 5. 목적지·표시 원·막힘 판정을 `scenes/player/mouse_mover.gd`(`MouseMover`, Player 자식 노드)로 분리, player.gd 313 → 254줄. HUD 칸 줄 5칸 너비로. 평타는 콤보 기억을 끊지도 늘리지도 않음(유지). GDD·CLAUDE.md 반영.
- 검증: verify/test 통과, shot으로 5칸 확인. 임시 시험: 도착 정지, 벽 정지, 평타 정지, 회피 시 목적지 지움. 리뷰: 위반 없음(키 재배치로 불 베기가 R → E로 옮겨짐, 의도대로).
- 다음 할 일: F5 확인 → 웨이브 스포너 + 오브젝트 풀. 4·5번 칸 스킬은 `/new-skill`로.
- 막힌 점: 없음.

## 2026-12-03 (웨이브 스포너 + 적 오브젝트 풀)
- 한 일: `WaveEntry`(적, 수) / `WaveData`(entries, spawn_interval 0.8, max_alive 12) / `RunData`(waves, wave_break_time 3). `data/waves/wave_01~03.tres`(무속성 8 → 불·물 12 → 4종 16), `run_default.tres`. `WaveSchedule.build()` 순수 함수(종류 번갈아 섞기) + `tests/test_wave_schedule.gd`. Events `arena_ready`, `wave_started(index, total, wave)`. RunManager: arena_ready → 1웨이브, wave_cleared → 3초 쉬고 다음, 마지막 클리어 → run_ended(true) 후 재시작(`_run_id`로 묵은 타이머 무시, `_ended`로 죽음·클리어 겹침 시 한 번만). `EnemyPool`(acquire/released, 쉬는 적은 트리 밖, predelete 때 free). Enemy는 사망 연출 뒤 `released`. Arena: 시험용 적·부활 삭제, 가장자리 랜덤 스폰(플레이어와 140px 이상), 간격·최대 수 지킴, 다 잡으면 wave_cleared. HUD 위 가운데 "웨이브 N/M", "웨이브 N 클리어!".
- 검증: verify/test 통과(27개), shot 확인. 임시 시험: 1웨이브 클리어 → 3초 뒤 2웨이브 시작, 바로바로 잡으면 인스턴스 1개 재사용. 리뷰 반영: 죽음·클리어 동시 시 이중 재시작 방지, 반환을 지연 처리 안에서 목록에 넣음(꺼내기와 겹침 방지), 스폰 대체 지점 단순화.
- 다음 할 일: F5로 웨이브 난이도·간격 확인. 웨이브 사이 체력 일부 회복(GDD)은 선택 화면 때. 적 수는 `alive` 전역 enemy_died로 셈 — 소환 같은 풀 밖 적이 생기면 풀 기준으로 바꾼다.
- 막힌 점: 없음.

## 2026-12-03 (웨이브 시간 제한)
- 한 일: 다 잡기만 있으면 피하며 기다렸다 몰아 잡는 게 정답이 돼서, 웨이브마다 `time_limit`(1웨이브 60초, 2웨이브 90초, 마지막은 0 = 없음). 시간이 끝나면 Arena가 `wave_timed_out` → RunManager가 쉬지 않고 다음 웨이브. 남은 적(살아 있는 적, 아직 안 나온 적)은 이어지고 다 잡아야 클리어. HUD에 "웨이브 N/M  0:42" 남은 시간. GDD에 웨이브 클리어 결정 추가.
- 검증: verify/test 통과(27개), shot 확인. 임시 시험: 1웨이브 2초로 줄여 시간 초과 → 2웨이브 시작, 이월된 적 4마리 포함 다 잡으면 clear1.
- 막힌 점: emit에 멤버 변수(`_wave_index`)를 넘기면, 먼저 받은 쪽이 그 자리에서 값을 바꿀 때 뒤에 받는 쪽이 바뀐 값을 받음. 지역 변수에 복사해서 넘김.
- 다음 할 일: F5로 시간 제한 감각 확인. 몰림은 적 종류(원거리·탱커·돌진)로 깸.

## 2026-12-03 (경험치·레벨업 + 웨이브 사이 선택 화면)
- 한 일: 적 잡으면 바로 경험치(`EnemyData.xp` 1). 다음 레벨 4 + 2×(레벨-1). Q 베기 하나로 시작, 찌르기·불 베기는 레벨업으로. 선택지(3장, 중복 없음): 새 스킬(빈 칸 있을 때, 안 가진 것) / 가진 스킬 대미지 +20% / 쿨타임 -10%(스킬당 3번). 판 시작 때 스킬 복사본을 만들어 강화(원본 .tres 그대로). 클리어 → 게임 멈추고 쌓인 레벨업만큼 선택 → 체력 30% 회복 → 2초 뒤 다음 웨이브(레벨업 없으면 회복 후 3초). 시간 초과 웨이브는 쌓아 둠. `scripts/level_up.gd`(순수 함수) + `tests/test_level_up.gd`(8개). `RunData`에 레벨업 수치, RunManager가 판 상태(레벨·경험치·칸·강화) 보유, 칸은 `skill_slots_changed`로 Player·HUD에. `LevelUpScreen`(카드 = Button + 스킬 색 네모, PROCESS_MODE_ALWAYS). HUD 체력 바 아래 경험치 바 + Lv. GDD에 결정 2줄.
- 검증: verify/test 통과(34개), shot(Lv 1, Q만 찬 칸). 임시 시험: 1웨이브 클리어 → 멈춤 + 카드 3장 → 고르면 풀림·칸 반영 → 회복 0.3 → 2웨이브. 원본 slash.tres 배율 1.5 그대로. 리뷰 반영: 선택 뒤 HUD 쿨타임 표시 유지, 판 시작 때 멈춤 해제, 카드 문구를 RunManager가 보냄, 색 네모 위치 @export.
- 막힌 점: GUT 테스트에서 `paused = true`면 GUT 대기도 멈춰 테스트가 멈춤 → 시험 중 `gut.process_mode = ALWAYS`로 우회. 선택 화면 스크린샷은 shot.sh로 띄울 수 없어 F5 확인으로 남김.

## 2026-12-03 (적 종류 + 공격 예고)
- 한 일: 대미지는 예고한 공격으로만(걷는 적 접촉 0). `EnemyAttack`(DASH/SLAM, 감지 거리, 준비·쉬기 시간, 대미지, 돌진 속도·거리, 원 반지름) + `EnemyData.attack`/`knockback_resist`. `EnemyAttacker`(Enemy 자식): 추적 → 준비(멈춤, Body 부풂·붉어짐 Tween 하나, 돌진 선 / 차오르는 빨간 원) → 공격 → 쉬기. 돌진형(기존 4종, `charger_dash.tres`: 90 / 0.5초 / 300·120px / 10 / 0.6초), 탱커형(`tank.tres`: 체력 120, 속도 25, ×1.8, 충돌체도 키움, 넉백 70% 덜, xp 3, `tank_slam.tres`: 40 / 0.8초 / 반지름 45 / 20 / 2초). 웨이브 2·3에 탱커 1·2. `PlayerHealth.take_hit`(무적이면 무시), 접촉은 돌진 중인 적만. GDD에 결정.
- 검증: verify/test 통과(39개, `test_enemy_attacker.gd` 5개 추가). 임시 시험: 돌진 10 맞음, 무적 중 0, 걷는 적 접촉 0, 탱커 원 안 20, 풀 재사용 시 상태·몸·원 초기화. 리뷰 반영: 원 채움 크기 초기화, 원 선 두께 @export, 접촉 대미지 한 번만 계산, 상태 전환 테스트.
- 다음 할 일: F5로 예고 감각 확인. 원거리형은 적 투사체 + 투사체 풀과 함께.
- 막힌 점: 없음.

## 2026-12-03 (돌진 거리 조정 + 회피 쿨타임 표시)
- 한 일: 돌진형이 너무 멀리서 와서 감지 90 → 30, 돌진 120 → 40px(처음 값의 1/3, 사용자 F5 확인 "나쁘지 않음", 세부는 차차). 회피 쿨타임 HUD: `Events.dodge_used(cooldown)`, 스킬 칸 오른쪽 6번째 칸 "회피"(색·글자 @export), 스킬 칸과 같은 막·남은 초.
- 검증: verify/test 통과(39개), shot으로 회피 칸 확인.

## 2026-12-04 (원거리형 적 + 투사체 풀)
- 한 일: `EnemyAttack.Kind.SHOOT`(사거리 120, 0.6초 예고: 멈춤·붉어짐·쏠 방향 24px 선 → 한 발 → 1.5초 쉬기). `Projectile`(Area2D, `scenes/projectiles/projectile.gd`) + `enemy_bullet.tscn`(빨간 원, layer enemy_projectile, mask player+wall, 140px/s, 8, 수명 3초, 벽에 사라짐, 무적이면 통과). `ProjectilePool`(아레나 노드, 씬별 재사용, 트리 밖 대기, predelete 때 free) — 플레이어 원거리 스킬도 나중에 같이 씀. Arena → EnemyPool → Enemy로 풀 참조를 넣어 줌(get_parent 없음). `take_hit`이 맞았는지 bool 반환. `shooter.tres`(체력 20, 속도 35, 보라, xp 2). 웨이브 2에 2, 3에 4. GDD에 원거리형 결정 + 다음 스킬 방향(이동기·범위기·방어기, 상황 = 태그) 기록.
- 검증: verify/test 통과(41개, SHOOT 상태 테스트 추가). 임시 시험: 예고 선 → 발사 → 맞으면 8, 무적 중 통과·벽에서 사라짐, 풀로 돌아감. 리뷰: 위반 없음.
- 막힌 점: 없음.

## 2026-12-04 (스킬 늘리기: 돌진 베기·회전 베기·막기 + 상황 태그 콤보)
- 한 일: `SkillData.action`(STRIKE/DASH_STRIKE/SPIN/BLOCK) + dash·block 필드 + `interrupts`. 새 스킬: 돌진 베기(60px/0.15초 후 베기, 베기·돌진, ×1.2, 쿨 5), 회전 베기(반지름 36, 베기·범위, ×1.0, 쿨 6), 막기(0.5초 앞 반원, 막기, 쿨 4, 대미지 없음 → 레벨업 대미지 강화 안 나옴). 찌르기 `interrupts`. 상황 태그: 적이 예고 중 = 예고중, 막힌 지 3초 이내 = 막힘(반격 한 번에 소모). 규칙 `*`(아무 태그) 지원, `SkillCombo.situation_multiplier`. 규칙 표: 예고중→찌르기 ×1.5(+ 공격 끊기), 막힘→* ×2, 돌진→범위 ×1.3. 최종 = 순서 × 상황 × 속성, 0.5~3.0. 스킬 실행을 `scenes/player/skill_caster.gd`(SkillCaster)로 분리(player.gd 254 → 213줄). `PlayerHealth.take_hit` → HitResult(HIT/IGNORED/BLOCKED), 막기 판정은 Player가 넣은 block_filter, 접촉·내려찍기·총알 모두 같은 길, 막으면 원인 적에 막힘. 총알은 막히면 사라짐.
- 검증: verify/test 통과(44개, 콤보 3개·레벨업 1개 추가). 임시 시험: 돌진 60px 후 앞 적 맞음, 회전 베기 뒤 적 맞음 + 돌진→범위 13(10×1.3), 막기 앞은 BLOCKED·뒤는 HIT, 막은 뒤 베기 30(×1.5×2), 막힘 한 번만, 예고 중 탱커 찌르기 18(×1.2×1.5) + 끊김. 리뷰 반영: 끊기를 태그 검사 밖으로, 대미지 0 스킬 테스트.
- start_skills는 커밋 전에 베기 하나로 되돌림. 스킬 6개 > 칸 5개라 칸이 차면 남은 스킬은 안 나옴(교체 화면은 스킬 칸 편집 기능에서).

## 2026-12-04 (칸 교체 화면)
- 한 일: 칸이 다 차도 안 가진 스킬 카드가 나옴. 고르면 "<스킬>: 어느 칸과 바꿀까요?" 단계(칸 5개 버튼: 키·이름·색 + 취소, 취소하면 카드로). `LevelUp.needs_slot`, `apply(..., slot)`이 칸을 교체하고 버린 스킬의 강화 기록을 지움. `level_up_offered`에 지금 칸, `level_up_chosen`에 칸 번호(-1 = 빈 칸 자동). 키 글자는 InputMap에서 읽음. GDD에 결정 기록(칸 순서 바꾸기는 나중).
- 검증: verify/test 통과(46개, 레벨업 테스트: 꽉 찬 칸에서 새 스킬 나옴, 교체+강화 기록 삭제, 칸 없이 적용하면 변화 없음). 임시 시험: 카드 → 칸 6버튼 → 취소 → 카드 1장 → 다시 → E칸 선택 → (0, 2) 전달, 교체 반영. 리뷰 위반 없음.
- 남음: 칸이 꽉 찼는데 칸 번호 없이 오면 선택만 소모됨(지금 UI로는 안 생김). 선택 화면이 RunManager 칸 배열을 그대로 봄(멈춘 동안만이라 지금은 안전).

## 2026-12-04 (보스)
- 한 일: 4웨이브 = 보스 "수문장" 단독(탱커 모양 3배·금색, 체력 800, 속도 30). `EnemyData.attack_cycle`로 돌진 → 원형 탄(12발) → 소환(돌진형 3마리)을 차례로 씀. `EnemyAttack.Kind` RING·SUMMON 추가(원으로 예고). 소환은 Enemy → EnemyPool → Arena 시그널로 꺼내고 `_alive`에 더해 클리어 판정에 포함. `scripts/boss_phase.gd`(체력 50%·25% → 단계, 단계마다 ×1.25)로 이동·예고·쉬기 시간이 빨라짐. `Events.boss_health_changed` → HUD 상단 보스 체력 바(0이면 숨김). 웨이브 3에 90초 제한. GDD 기록.
- 검증: verify/test 통과(52개, boss_phase 3·attacker 2 추가). shot: 웨이브 1/4 표시, 보스 바 숨김 확인. 임시 시험: 보스 바 800/800, 원형 탄 12발, 소환 3마리 + alive 4, 40% 배율 1.25, 20% 1.5625, 죽으면 바 0. 리뷰 위반 없음.
- 남음: 소환은 max_alive를 무시함(의도). 찌르기·막기 끊기가 보스 원형 탄·소환 예고도 끊음 — F5에서 너무 쉬우면 `EnemyAttack`에 끊기 면역 필드를 검토.

## 2026-12-04 (결과 화면 + 메인 화면 + 세이브)
- 한 일: 게임은 메인 화면(`scenes/ui/main_menu.tscn`: 제목 = 프로젝트 이름, 재화, 시작·종료)부터. 판이 끝나면 1초 뒤 멈추고 결과 화면(`result_screen`: 승패, 웨이브, 처치, 레벨, 얻은·보유 재화, 다시 하기·메인으로). 화면 전환은 RunManager `_go_to`만. 재화 = `RunReward.reward`(처치×1 + 지나온 웨이브×10 + 승리 50, RunData). 세이브: `SaveData`(순수: defaults/parse/migrate v0→v1/stringify), `SaveManager`(읽기, .tmp에 쓰고 바꿔 넣기, 깨진 파일은 .bad, .tmp만 남았으면 복구, .bad로 못 옮기면 그 실행 동안 저장 막음). 판 끝에 저장. project.godot: 이름 Strikeweave, 세이브 폴더는 `custom_user_dir_name="strike-weave"`로 고정(이름을 바꾸면 user:// 폴더가 옮겨지는 것 방지).
- 검증: verify/test 통과(60개, save_data 6·run_reward 3 추가). shot: 메인 화면. 임시 시험: 저장 두 번 덮어쓰기·.tmp 안 남음, 깨진 파일 → .bad + 0, .tmp 복구, 패배 → 결과(처치 5 + 웨이브 2 = 25) 표시·멈춤·파일 저장. 리뷰 반영: .bad 이동 실패 시 저장 막기, .tmp 복구, 저장 실패 경고.
- 남음: 결과 화면은 스크린샷 못 봄(F5). `Events.run_ended`는 지금 듣는 곳 없음(남겨 둠). 이전 이름으로 생긴 `%APPDATA%/Godot/app_userdata/Strikeweave` 폴더(로그·캐시뿐)는 지워도 됨.
- 막힌 점: GUT 임시 테스트가 멈춘 트리에서 wait_seconds로 멈춤 → gut과 테스트 스크립트 둘 다 PROCESS_MODE_ALWAYS. `JSON.parse_string`은 깨진 입력에 엔진 오류를 찍어 GUT가 실패 처리 → `JSON.new().parse()`.

## 2026-12-04 (플레이어·적 몸 충돌)
- 한 일: 플레이어와 적이 서로 막힘(player mask 4 → 6, enemy mask 6 → 7). 회피 중에는 플레이어의 적 mask와 자기 layer를 둘 다 꺼서 적 사이로 빠져나가고 적도 밀려나지 않음(`_start_dodge`/`_end_dodge`). 돌진 베기는 적에 닿으면 그 자리에서 멈춤.
- 검증: verify/test 통과(60개). 임시 시험: 30px 앞 적에 걸어가면 16.6px에서 막힘, 회피로 통과하고 적 위치 그대로, 끝나면 mask 6·layer 1. 리뷰 생략(작은 변경).
- 남음: 회피 중 player layer가 꺼져 적 총알도 몸에 안 닿음(회피 무적 0.2초 > 회피 0.18초라 결과는 같음).

## 2026-12-04 (무기 강화)
- 한 일: `WeaponUpgrade`(순수: damage/cost/can_upgrade), `WeaponData`에 max_level 5·damage_per_level 2·upgrade_costs 50/100/200/350/500(`upgrade_level` 필드 삭제). 세이브 v2 `weapon_levels`(v1 → v2 변환, 값 정리), `SaveManager.get_weapon_level(weapon)`(최대로 자름)·`try_upgrade_weapon`(저장 실패 시 되돌림). 메인 화면 강화 줄("기본 무기 Lv n/5 · 대미지 a → b · 비용 c" + [강화], 모자라거나 최대면 꺼짐). `scenes/player/weapon_visual.gd`: 단계별 선 색 → 빛 테두리 → 베기 궤적 → 끝 불꽃(CPUParticles2D) → 금색·빛 숨쉬기(단계 기준은 @export). Player가 판 시작 때 단계를 읽어 caster.damage·궤적 반영.
- 검증: verify/test 통과(66개, weapon_upgrade 4·save v2 2 추가). 임시 시험: 재화 160 → 강화 2번(50+100) 후 3번째 거절, 파일 {currency 10, default 2}, 메뉴 "Lv 2/5 · 14 → 16 · 비용 200" 버튼 꺼짐, 아레나 대미지 14·빛 있음·궤적 없음. shot: 5단계 금색 선 + 불꽃, 메인 화면(실제 세이브 재화 38이 v1에서 읽힘). 리뷰 반영: 단계 기준 @export, 최대 단계 자르기.
- 남음: 강화 저장 실패 시 메뉴에 따로 알림 없음(값은 되돌아감).

## 2026-12-04 (원거리 스킬)
- 한 일: 원거리 스킬 4개(`data/skills/` sword_wave 검기, throwing_dagger 투척 단검, magic_bolt 마법탄, piercing_wave 관통 검기) + 투사체 씬 3개(`scenes/projectiles/` sword_wave 초승달, dagger, magic_bolt, 레이어 player_projectile, 마스크 적+벽, 색은 스킬 색). `Projectile.launch_skill`(적에 닿으면 on_hit, 관통 수만큼 지나감, reset에서 초기화). `SkillCaster._shoot`: 같은 베기 모션 + 투사체, 맞히면 근접과 같은 `_hit_enemy`(넉백 기준만 맞은 위치). `SkillData.projectile_range`(수명 = 거리 ÷ 속도). Arena가 플레이어에 투사체 풀을 넣음. 스킬 풀 10개. 데이터 규칙 테스트 `tests/test_skill_rules.gd`(원거리 날아가는 시간 ≤ 1초, 투사체 씬 있음).
- 검증: verify/test 통과(68개). 임시 시험: 검기 9, 그 뒤 단검(베기→찌르기) 12, 관통 검기 5마리 중 앞 4마리 8씩, 마법탄→물 속성 15, 다 쓴 투사체는 풀로. shot: 투사체 4종 모양(3배 확대). 리뷰 위반 없음.
- 남음: start_skills 시험용(베기 + 원거리 4) → 확인 뒤 베기 하나로.
- 범위 추가(같은 날, F5 피드백 "원거리가 단일만"): 검기 판정 높이 22 → 40px + `Projectile.hit_all_on_contact`(처음 닿은 프레임에 같이 닿은 적 모두, 관통 없음). 마법탄 `SkillData.explode_radius` 28(맞은 자리 원 안 모두 같은 대미지, `_strike` 재사용, 노란 원 번쩍임). 투척 단검은 단일 유지, 관통 검기는 같은 넓은 판정. 임시 시험: 검기 줄(y -15/0/15) 9씩·40 떨어진 적 0·뒤 적 0, 마법탄 맞은 적·옆 적 10, 먼 적 0. 리뷰 반영: 폭발 시작 크기 @export, 지연 종료가 다시 꺼낸 투사체를 끝내지 않게.

## 2026-12-04 (스킬 해금)
- 한 일: `SkillData.unlock_cost`(0 = 기본). 잠금 4개: 돌진 베기 80, 회전 베기 100, 마법탄 120, 관통 검기 150. `SkillUnlock`(순수: is_unlocked/available/can_unlock). 세이브 v3 `unlocked_skills`(문자열만·중복 제거), `SaveManager.unlocked_skill_ids()`(복사본)·`try_unlock_skill`(저장 실패 시 되돌림). RunManager가 판 시작 때 해금된 풀(`_pool`)을 정해 `LevelUp.make_choices(..., pool)`에 넘김(풀 인자 필수, 빈 풀 = 새 스킬 없음). 메인 화면 배치: 왼쪽 무기 강화, 가운데 시작·종료, 오른쪽 스킬 목록(색·이름·태그 + 보유 / "80 해금" 버튼, 모자라면 꺼짐). 시작 칸은 해금과 무관.
- 검증: verify/test 통과(73개, skill_unlock 3·save v3 1·level_up 풀 1 추가). 임시 시험: 해금 전 카드 풀 6개(돌진 베기 없음) → 메뉴에서 돌진 베기 해금(재화 100 → 20, 파일 v3 저장, 줄 "보유") → 풀에 돌진 베기 추가, 회전 베기는 재화 부족으로 거절. shot: 메인 화면 3열 배치. 리뷰 반영: 빈 풀이면 잠긴 스킬까지 나오던 대체 동작 제거, 해금 목록 복사본 반환.

## 2026-12-04 (내려찍기)
- 한 일: `SkillData.Action.SLAM` + `hit_delay`·`hit_offset`. SkillCaster: 들어 올리는 동안 무기(pivot) 1.4배 Tween → 앞 24px에 반지름 30 `_strike`(같은 대미지 경로) + 원 번쩍임(폭발 이펙트 재사용), 회피·사망 시 취소. `data/skills/slam.tres`(강타, ×1.6, 쿨 5, 해금 100), 규칙 강타 → 찌르기 ×1.4, 스킬 풀 11개. GDD 근접 5개 완성.
- 검증: verify/test 통과(74개, 강타→찌르기 데이터 규칙 1 추가). 임시 시험: 0.1초엔 안 맞음·무기 1.4배, 0.2초에 16, 이어서 찌르기 17(12×1.4), 회피로 취소하면 0·무기 원래 크기. 리뷰: 위반 없음.
- 남음: `skill_caster.gd` 298줄 — 다음 스킬 전에 이펙트(`_play_*`) 분리 필요.
- 정리(같은 날): 스킬 그림을 `scenes/player/skill_effects.gd`(SkillEffects: 베기·회전·폭발·무기 들어 올리기·막기 호)로 분리, `skill_caster.gd`는 판정·대미지·타이머만(298 → 175줄). player.tscn에 SkillEffects 노드. 시작 칸 F를 관통 검기 → 내려찍기(시험용). 다시 확인한 임시 시험: 베기 15, 회전 뒤 적 10, 막기 BLOCKED·끝나면 호 숨김, 내려찍기 취소 시 무기 원래 크기, 막힌 적 내려찍기 32(16×2), 돌진 60px. 리뷰: 위반 없음, 주석 1곳·들어 올리는 시간 0이면 바로 찍기 반영.

### 2026-12-04 상태 효과
- 한 일: `StatusEffect` 리소스(BLEED/CHILL), 순수 로직 `scripts/status_tracker.gd` + 테스트 5개, 적 `StatusMarks`(발밑 원·빙결 몸 색), Enemy에 트래커(출혈은 `_apply_damage`로 번쩍임만, 빙결은 `attacker.speed_scale = 단계 × 감속`, 상황 태그 추가, reset·사망 시 지움), SkillCaster `_hit_enemy` 뒤 효과 적용(근접·원거리 공통). 데이터 `data/effects/bleed·chill.tres`, 찌르기·투척 단검 = 출혈, 관통 검기 = 빙결(하늘색), 규칙 출혈→베기 ×1.2, 빙결→강타 ×1.5. `SkillData.effects`의 쓰지 않던 `Array[Resource]` 자리를 `Array[StatusEffect]`로 바꿈.
- 확인: verify OK, 테스트 79개 통과. 임시 시험: 찌르기 출혈 3초 합 12(2×6), 출혈 중 태그, 빙결 속도 0.6·이동 15.5px/0.5초, 빙결→내려찍기 24, 풀 reset 후 효과 없음, 출혈 틱이 넉백을 지우지 않음. 스크린샷으로 발밑 원 확인.
- 리뷰: 출혈이 take_damage를 거쳐 넉백을 지우고 흔들림 → `_apply_damage` 분리. 매 프레임 갱신 → 효과 수가 바뀔 때만. 반영함.
- 남은 것: 예고 중에 빙결이 걸리면 지금 예고 시간은 그대로(다음부터 느려짐). enemy.gd 282줄(300 가까움, 다음에 늘리면 분리).
- 다음 할 일: 일시정지 메뉴(Esc).

### 2026-12-04 일시정지 메뉴
- 한 일: `scenes/ui/pause_menu.tscn/gd`(Esc → `Events.pause_requested`, 멈춘 동안 동작), Events 시그널 3개(`pause_requested`, `pause_changed`, `run_abandoned`). RunManager: 멈춤 결정(레벨업 선택 중·판 끝난 뒤·아레나 밖이면 무시), 그만두기 = 죽음과 같은 보상 저장 후 이동(`_grant_reward`로 `_end_run`과 공유), 웨이브 사이 쉬는 타이머도 멈춤(`create_timer(t, false)`), `game_time()`(멈추면 같이 멈춤). SkillCaster·Enemy가 실제 시간 대신 `RunManager.game_time()` 사용(shortcut 2개 해결, 레벨업 중에도 콤보 시간이 흐르던 문제 포함). Arena에 PauseMenu.
- 확인: verify OK, 테스트 79개 통과. 임시 시험: 진행 중 0.2초 → 0.31 흐름, 멈춘 0.3초 동안 0.000, 레벨업 중·판 끝난 뒤 Esc 무시, 그만두기 보상(처치 7 → 7) 저장. 스크린샷으로 메뉴 확인.
- 리뷰: 위반 없음. 나중에 멈춘 중에도 판이 끝날 수 있게 바뀌면 `_end_run`에서 메뉴를 닫아야 함.
- 다음 할 일: 웨이브 6개 + 밸런스.

### 2026-12-04 웨이브 6개 + 밸런스
- 한 일: 일반 웨이브 6개 + 보스(wave_04 → wave_07로 이름 변경, 새 wave_04~06). 엘리트 돌진형 `data/enemies/elite_charger.tres`. `run_default.tres` waves 7개, 시작 칸 베기 하나. 데이터 규칙 테스트 `tests/test_wave_data.gd`(일반 6 + 마지막 보스, 적 비어 있지 않음, 체력 합·시간 제한이 줄지 않음).
- 확인: verify OK, 테스트 82개 통과. 스크린샷: 엘리트(주황, 1.5배) 구분됨, HUD 웨이브 1/7.
- 리뷰: 위반 없음(웨이브 수를 4로 가정한 코드 없음).
- 남은 것: 실제 난이도는 직접 한 판으로 확인.

### 2026-12-04 타격·사망 이펙트
- 한 일: `scenes/effects/burst_effect.gd`(BurstEffect, CPUParticles2D 한 번 터짐, 끝나면 released), `hit_spark.tscn`·`death_burst.tscn`(투명해지며 작아짐), `scenes/arena/effect_pool.gd`(EffectPool, 투사체 풀과 같은 구조, count개 겹쳐 터뜨리기). Enemy: 타격 불꽃(맞은 방향, 콤보 보너스면 초록 ×2), 사망 폭발(적 색 × 크기 배율). EnemyPool·Arena가 풀을 넣어 줌. 테스트 `tests/test_effect_pool.gd`(돌아오기·재사용·초기화·개수).
- 확인: verify OK, 테스트 84개 통과. 스크린샷: 처음엔 조각이 1~3px라 안 보여 크기를 키움(불꽃 2~3, 폭발 3~5), 느리게 재생해 불꽃·초록 콤보 불꽃·폭발 확인.
- 리뷰: 위반 없음. enemy.gd 296줄 → 다음에 늘리면 먼저 분리.

### 2026-12-04 콤보 연출 1차
- 한 일: `scenes/arena/arena_camera.gd`(ArenaCamera: 흔들림 offset, 히트스톱 Engine.time_scale, 실제 시간 기준, PROCESS_MODE_ALWAYS, 나갈 때 time_scale 1). Events `combo_landed(multiplier)`(SkillCaster, 배율 > 1), `player_hurt(amount)`(PlayerHealth). arena.tscn에 Camera(320, 180).
- 확인: verify OK, 테스트 84개 통과. 임시 시험: 히트스톱 3번 겹쳐도 한 번(실제 91ms), 흔들림 뒤 offset 0, 멈춤 중에도 히트스톱 끝남, 씬에서 빠지면 time_scale 1. 스크린샷: 카메라 넣은 뒤 화면 위치 같음.
- 리뷰: 위반 없음. 흔들림 비교를 자른 세기로 하도록 수정. 사운드가 생기면 히트스톱 중 재생 속도 확인.

### 2026-12-04 enemy.gd 분리 + 콤보 숫자 강조
- 한 일: 콤보 배율 글자를 Enemy에서 `scenes/effects/combo_popups.gd`(ComboPopups, Arena 자식, Label 풀)로 옮김(enemy.gd 296 → 260줄, 팝업 shortcut 해결). 배율 클수록 크게(10~20px)·금색(×2 이상)·툭 튀기. `scripts/combo_counter.gd`(HIT 수 순수 로직) + 테스트 2개, HUD 오른쪽 위 "N 콤보"(게임 시간 기준 끊김). Events `combo_landed(multiplier, at)`, 보너스·감소 모두 보냄(카메라·HIT 수는 보너스만).
- 확인: verify OK, 테스트 86개 통과. 임시 시험: 글자 크기 ×1.5=13, ×2.5=18, ×3=20, ×0.7=10, Label 재사용, 감소는 HIT 수를 끊지도 세지도 않음, 끊기면 숨김. 스크린샷 확인.
- 리뷰: 위반 없음.

### 2026-12-04 코드 점검 1·2 테스트 추가
- 한 일: `tests/test_save_manager.gd`(임시 경로: 저장·읽기, 깨진 파일 → .bad + 기본값, .tmp만 있을 때 복구, 저장 실패 시 해금·강화·재화 되돌림, 저장 막힘). `tests/test_run_flow.gd`(RunManager·Arena 실제로 띄움, 웨이브 1·2 수치를 잠깐 줄였다 되돌림: 웨이브 1 시간 초과 → 남은 적이 웨이브 2로 이어짐 → 다 잡으면 wave_cleared(1) 한 번만). 게임 코드는 안 바꿈.
- 확인: verify OK, 테스트 92개 통과.
- 남은 것: 소환된 적 수 세기는 흐름 테스트에 없음(보스 웨이브라 시간이 김).

### 2026-12-04 F5 확인 + 코드 점검 3·4
- 사용자 F5 확인: F5 확인 모음 8개 모두 버그 없음.
- 한 일: Enemy `spawn_id`(reset마다 +1)·`is_dead()`. SkillCaster `_hit_enemy`는 죽은 적이면 바로 return(같은 프레임 시체에 콤보 글자·히트스톱·HIT 수 안 나옴). Projectile은 쏠 때 쏜 적의 spawn_id를 저장하고, 막혔을 때 다르면(죽고 재사용됨) 막힘 표시를 안 붙임.
- 확인: verify OK, 테스트 92개 통과. 임시 시험: 살아 있을 때 콤보 1·죽은 뒤 추가 0, 막힘 대조군 true·재사용 적 false.

### 2026-12-04 설정 화면
- 한 일: 세이브 v4(`SaveData.DEFAULT_SETTINGS`: shake·hitstop·fullscreen·volume, v3 → v4 변환·값 정리). `scripts/game_settings.gd`(전체 화면·Master 음량 적용). SaveManager `get_setting`·`set_setting`(바로 적용), 시작 때 적용. `scenes/ui/settings_menu.tscn/gd`(CheckButton 3·음량 슬라이더·닫기, 닫을 때 저장, Esc로 닫기). 메인 화면·일시정지 메뉴에 "설정" 버튼. ArenaCamera가 흔들림·히트스톱 설정을 따름.
- 확인: verify OK, 테스트 94개 통과(v4 변환·값 정리 2개 추가, 새 필드 때문에 기대값 2곳 갱신). 임시 시험: 끄면 흔들림·히트스톱 없음, 다시 켜면 동작, 음량 바로 적용, Esc로 닫히고 저장 → 다시 읽어도 유지. 스크린샷: 설정 창 뒤 글자가 비쳐 불투명 판 추가.
- 리뷰: 위반 없음. 설정 창을 연 채 강제 종료하면 바뀐 설정은 저장 안 됨(닫을 때 저장).

### 2026-12-04 무기 강화 겉모습
- 한 일: 조준선(AimLine) → 칼 모양 `Blade`(Polygon2D + `shaders/weapon_glow.gdshader`: 은은한 빛 + 쓸고 가는 밝은 띠, Polygon2D라 vertex 로컬 좌표 사용). `weapon_visual.gd` 다시 씀: 단계별 칼날 색, 빛 셰이더, 뒤 빛(더하기 블렌드), 그라데이션·가늘어지는 궤적, 칼끝 불꽃, 최대 단계 숨쉬기·빛 띠 2배. 타격 이펙트: 단계 4부터 무기 색 불꽃, 5는 금색 폭발(SkillCaster `_play_weapon_hit`, Arena가 effect_pool 주입).
- 확인: verify OK, 테스트 94개 통과. 스크린샷 0~5단계 나란히: 뒤 빛이 갈색 테두리처럼 보여 밝기·더하기 블렌드로 조정.
- 리뷰: 위반 없음. 참고: apply()는 한 번만 부른다는 전제(플레이어 재사용 시 효과가 겹침), 타격마다 이펙트 1~2개 추가라 큰 웨이브 프레임 확인 필요.

### 2026-12-04 풀 3개 중복 정리(코드 점검 5번)
- 한 일: `scenes/arena/node_pool.gd`(`NodePool`: 씬별 쉬는 목록, `_take`·`_created`·`_parked`, 다음 프레임 `_park`(이미 빠졌으면 무시), PREDELETE 정리). EnemyPool·ProjectilePool·EffectPool이 상속하고 꺼내기만 남김(153 → 116줄). EnemyPool은 다시 쓰는 적만 reset(`is_node_ready()`), 새 적은 `_ready`에서.
- 확인: verify OK, 테스트 96개 통과(`tests/test_node_pool.gd` 2개: 투사체 재사용, 적 재사용 시 체력·spawn_id 한 번만 reset).
- 리뷰: 위반 없음. 동작 변화 없음("이미 빠졌으면 무시" 검사가 적·투사체에도 생김).

### 2026-12-04 효과음(코드 생성)
- 한 일: `SfxData`·`SfxLibrary`(resources), `data/sfx/library.tres`(10종), `scripts/sfx_synth.gd`(SfxData → 16비트 모노 AudioStreamWAV, 사각·사인·노이즈, 끊어 오르는 음 steps, 시작·끝 0으로 페이드), 오토로드 `Sfx`(시작 때 한 번 생성, 재생기 8개 돌려 쓰기, 멈춤 중에도 소리, id별 최소 간격, 피치 흔들림). Events 시그널로 사망·피격·콤보·회피·레벨업·웨이브·판 종료, SkillCaster가 휘두름(막기 제외)·타격 직접 호출.
- 확인: verify OK, 테스트 102개 통과(`tests/test_sfx_synth.gd` 6개). 사인파 테스트의 교차 세기 조건이 틀려서 테스트를 고침(합성 결과는 따로 찍어 88회 맞음 확인).
- 리뷰: 위반 없음. 막기에서도 휘두름 소리가 나던 것 고침.

### 2026-12-04 스킬·적별 효과음
- 한 일: `SfxData.layer`(소리 섞기, SfxSynth `_samples` + 최대 4겹 합치기), library 25종(칼 휙·챙, 찌르기, 불, 회전, 돌진, 내려찍기, 검기, 마법탄·번개, 막기, 탱크·보스 사망). SkillData `cast_sfx`·`hit_sfx`, EnemyData `death_sfx`(빈 값 = 무음), 스킬 12개·탱크·보스 .tres에 지정. SkillCaster가 쓸 때(내려찍기는 내려칠 때)·맞힐 때·막아 냈을 때, Enemy가 죽을 때 데이터의 id로 냄(Sfx는 enemy_died를 더 듣지 않음).
- 확인: verify OK, 테스트 105개 통과(겹치기 2개, 데이터의 소리 id가 모두 라이브러리에 있는지 1개 추가).
- 리뷰: 위반 없음.

### 2026-12-04 효과음 파일(Kenney CC0)
- 한 일: Kenney 팩 4개(Impact Sounds·RPG Audio·Sci-fi Sounds·Digital Audio, 모두 CC0) 받아 쓰는 파일 77개만 `assets/audio/sfx/`에 복사, `assets/CREDITS.md` 기록. `SfxData.streams`(무작위 하나)·`file_volume`(기본 0.7), Sfx는 파일이 없을 때만 코드 합성. library.tres 25종 모두 파일 연결(id 그대로라 스킬·적 데이터 변경 없음).
- 확인: verify OK, 테스트 106개 통과(`test_library_files_load`: 모든 소리에 파일, 길이 0.01~3초). 이 테스트가 불 베기에 고른 thrusterFire가 5초 반복음인 것을 잡아 explosionCrunch로 바꿈.
- 리뷰: 위반 없음. 반복(loop) 설정된 파일 없음, 안 쓰는 파일 없음.

### 2026-12-04 HIT 수 + 평타 소리 구분
- 계기: F5에서 "콤보가 안 나온다" → 확인 결과 정상(평타는 콤보 아님, 시작 칸은 베기 하나라 순서 콤보 불가, "N 콤보"는 2부터). 사용자 결정: 콤보 규칙은 그대로, 대신 모든 타격을 세는 HIT 표시 추가.
- 한 일: `Events.enemy_hit_landed`(SkillCaster `_hit_enemy`에서), HUD `HitLabel` + `Hit Count` 그룹(hit_chain_time 2초·hit_min_shown 2·"%d HIT"), 기존 ComboCounter 재사용, 툭 튀기는 `_punch()`로 콤보와 공용. library: `swing` = cloth 1~4, `hit` = impactGeneric_light ×5(새 파일 5개, Impact 팩).
- 확인: verify OK, 테스트 106개 통과. 임시 시험: 실제 아레나에서 평타 4번 → "4 HIT", 콤보 표시 없음, 1타는 안 보임. 베기→찌르기 → combo_landed·"2 콤보" 정상. 스크린샷: "5 HIT"(흰) 아래 "2 콤보"(금) 겹치지 않음.
- 리뷰: 위반 없음.

- 고침(같은 날): F5에서 평타·베기 소리가 여전히 같다 → basic_attack.tres가 sword_swing·sword_hit를 가리키고 있었음(앞 작업에서 잘못 지정). swing·hit로 바꿈.
- 고침(같은 날): 평타 소리가 짧고 작아 키보드 소리에 묻힘 → swing(천 휙) file_volume 1.8, hit = impactPunch_medium ×5(더 묵직, 음량 1.0). impactGeneric_light 파일 5개는 빼서 지움.
- 고침(같은 날): HUD 글자 통일 → "N 콤보"를 "N COMBO"로(HIT와 같이 영어). hud.gd combo_format.

### 2026-12-04 스킬 칸 이름·태그 표시
- 한 일: `hud.gd` `_build_slot`에 태그 첫 글자 Label(칸 안 오른쪽 아래, 최대 2개)·스킬 이름 Label(칸 밑) 추가, 글자 크기·색·최대 태그 수 `@export`. `hud.tscn` SkillBar 간격 4 → 10(이름 겹침 때문, 위치만 조정).
- 확인: verify OK, 테스트 106개 통과. 스크린샷: 첫 장에서 "돌진 베기"·"마법탄" 이름이 붙어 보여 간격을 넓힘 → 겹치지 않음.
- 리뷰 생략(작은 변경: 스크립트 1개 약 20줄, 씬은 offset·간격만).
- 고침(같은 날): 창이 너무 작음 → project.godot `window_width_override=1280`·`window_height_override=720`(게임 해상도 640×360 그대로, 창만 2배. integer scale이라 픽셀 선명). 전체 화면은 설정에서.
- 고침(같은 날): F5에서 "투척 단검"이 옆 이름과 붙음 → 칸 너비(28px)를 넘는 이름은 띄어쓰기를 줄바꿈으로(자동 줄바꿈은 한글 글자 사이에서도 끊어서 직접 바꿈), 이름 상자를 넓게 잡고 가운데 정렬(좁으면 오른쪽으로만 늘어나 어긋났음). 두 줄 이름 아래 끝이 화면 아래 끝에 거의 닿음(358/360).

### 2026-12-04 캐릭터·적 모양(도형)
- 계기: 사용자가 상용 게임 이미지와 비교 — "너무 단촐하다, 적어도 캐릭터는 나와야". 아트 방향 C(도형 다듬기, 직접 그림과 섞어도 됨)로 결정.
- 한 일: `enemy.tscn` 둥근 몸 + Shadow + Outline(뒤, 1.2배 어두운 도형). 상속 씬 `enemy_charger`(뿔·송곳니·명암)·`enemy_tank`(갑옷판·리벳·금·다리, 외곽선 1.1배)·`enemy_shooter`(마름모·외눈·떠 있는 조각)·`enemy_boss`(왕관·보석·망토·입). 적 데이터 8개 scene을 종류별로. 플레이어: 후드·얼굴·망토·스카프·발·외곽선·그림자·눈. 새 `scenes/effects/blink.gd`(가끔 깜빡임, 풀에서 다시 나오면 초기화). `player.gd` 눈이 조준 방향으로 `eye_look`px.
- 확인: verify OK, 테스트 106개 통과. 스크린샷 2번(처음엔 평면 → 외곽선·그림자·명암 추가 후 다시, 탱크 외곽선이 두꺼워 1.1배로).
- 리뷰: 위반 없음. 참고: 빙결 색(Body.self_modulate)이 몸통에만 들고 눈·뿔엔 안 듦.

### 2026-12-04 칼 모션 + 흔들림
- 계기: 사용자 "칼은 가만히 있고 반경만 움직인다, 방향은 실선으로 하고 칼이 움직이게. 이미지만 넣은 느낌".
- 한 일: `player.tscn` WeaponPivot 아래 AimLine(흐린 실선)·Hand(칼을 쥔 손, Blade를 그 아래로). `skill_effects.gd` 손 모션(휘두르기 좌우 번갈아·찌르기·회전·들어올리기·막기·평소 자세 복귀). `SkillData.motion`(SWING/THRUST), thrust·throwing_dagger = THRUST. 새 `scenes/effects/sway.gd`(스카프 꼬리·보스 망토·사수 조각). `enemy.gd` 이동 중 Body 통통 튀기(`walk_bob_height/speed`, reset에서 초기화).
- 확인: verify OK, 테스트 106개 통과, 포즈 4개 스크린샷.
- 리뷰: 회전 베기 뒤 칼이 거꾸로 한 바퀴 되감기는 버그 → `_to_rest`에서 각도를 -PI~PI로 맞춰 고침.

### 2026-12-04 UI 테마 + 메인 메뉴 (UI/UX 1단계)
- 계기: 사용자가 Godot UI 스킬·MCP 정리 문서를 주며 UI/UX 개선 요청. 스킬 GodotPrompter `godot-ui`(MIT, 마크다운만)를 사용자가 `.claude/skills/`에 설치. MCP는 에디터 플러그인이 필요하고 verify/shot 흐름과 겹쳐 쓰지 않음.
- 한 일: Galmuri 폰트(OFL) 4종 `assets/fonts/galmuri/` + 픽셀 선명 import(antialiasing·hinting·subpixel 끔), CREDITS. 공용 테마 `main_theme.tres`(버튼 5상태·패널·라벨 그림자·슬라이더·체크박스), `project.godot` gui/theme/custom. 메인 메뉴: 그라데이션 하늘·바닥·불티(CPUParticles2D)·제목 금색 굵은 픽셀 글씨 떠 있기, 무기 강화·스킬 해금을 패널로, 새 `scenes/ui/menu_stage.gd`(캐릭터·적 씬의 Visual만 복사해 바닥에 세우고 숨쉬기).
- 확인: verify OK, 테스트 106개 통과, 메인 메뉴·전투 화면 스크린샷.
- 리뷰: 위반 없음.
- 남은 것: HUD 글자 크기(7·8·10·11)가 12 기준이 아니라 2단계에서 정리.

### 2026-12-04 UI 2단계 전투 화면
- 한 일: 테마에 글자 종류 LabelTiny(Galmuri7 8px, 영문·숫자만)·LabelSmall/LabelMedium(Galmuri9 10px)·LabelBold/LabelTitle(굵게 12/24). 새 `scenes/ui/skill_slot_bar.gd`(SkillSlotBar: 스킬 칸·쿨타임, hud.gd에서 분리 → hud.gd 281→약 160줄). `hud.tscn` StatusPanel(체력·체력 숫자·경험치·Lv)·WavePanel·보스 바 테두리·HIT/COMBO 굵은 글씨, 스킬 칸 Panel 테두리. 레벨업 카드(색 띠·머리글·본문·태그, 고르면 커짐), 일시정지·결과 화면 Frame 패널 + 굵은 제목.
- 확인: verify OK, 테스트 106개 통과, HUD·레벨업·일시정지·결과 스크린샷. 8px 폰트는 한글이 뭉개져(불→붇) 한글 작은 글씨는 10px로, 두 줄 이름이 화면 밖으로 잘려 스킬 칸을 8px 올림.
- 리뷰: 카드를 지울 때 hover 신호가 트리 밖에서 Tween을 만들 수 있음 → `_hover`에 is_inside_tree 확인 추가.

### 2026-12-05 UI 3단계 손맛 + 개발 환경 문서
- 한 일: 새 `scenes/ui/screen_fade.gd`(ScreenFade, RunManager 자식, `_go_to`가 덮기 → 씬 교체 → 한 프레임 뒤 걷기, 그 사이 연타·Esc 무시). `Sfx`가 `node_added`로 모든 버튼에 ui_hover(마우스·키보드 선택, 비활성 제외)·ui_click 소리 연결, Kenney Interface Sounds(CC0) tick 2·click 2. 레벨업 제목 내려오기·카드 차례로 튀어나오기(hover와 같은 Tween 칸), 일시정지·결과 패널 커지며 나타나기, HUD 체력 바 흰 잔상(HealthTrail).
- CLAUDE.md 개발 환경: PowerShell 기본, godot은 Windows PATH의 godot.exe(래퍼·별칭 의존 안 함), 하네스 .sh는 POSIX sh라 PowerShell에서 직접 돌릴 땐 `sh` 붙이기. hook·명령 파일에 bash 전용 문법 없음 확인.
- 확인: verify OK, 테스트 106개 통과, 카드 튀어나오기·체력 잔상 스크린샷.
- 리뷰: 씬 교체가 프레임 끝이라 플래그를 한 프레임 뒤에 풀도록, 페이드 중 Esc 일시정지 막기, 카드 시작 크기 0 → 0.01로 고침.

### 2026-12-05 ① 때리는 손맛 + macOS 개발 환경
- 한 일: `Events.damage_dealt(amount, at, multiplier, is_skill)`를 `SkillCaster._hit_enemy`에서 보냄. 새 `scenes/effects/damage_numbers.gd`(DamageNumbers, Label 풀, 튀어 올랐다 포물선으로 떨어지며 사라짐, 보통 흰색·보너스 금색 크게·감소 작은 빨강, arena.tscn에 노드). ArenaCamera가 모든 타격에 작은 흔들림·히트스톱(평타 0.6px·0.012초, 스킬 1.2px·0.03초, 콤보는 기존 큰 반응이 덮음). Enemy 피격 때 찌그러짐(squash_scale 1.3×0.7 → 탄성 복귀, 떨림과 같은 병렬 Tween). hit_spark·death_burst 양·크기 키우고, death_burst에 하얀 원 번쩍(자식 Flash, GradientTexture2D 원). BurstEffect가 자식 CPUParticles2D도 같이 터뜨리고 끔. 새 테스트 `tests/test_damage_numbers.gd` 5개.
- macOS: `godot`을 `/opt/homebrew/bin/godot` 링크로, `git config core.fileMode false` + `.claude/*.sh` chmod +x(Stop hook이 `Permission denied`로 실패했음). CLAUDE.md 개발 환경에 macOS 줄.
- 버그 수정: Mac 에디터에서 arena.tscn이 다시 저장되면서 VisualBottom(아래 벽 그림)이 (-2, -120) 옮겨져 벽이 화면 중간에 그려졌음(충돌은 제자리). offset을 -320/-8/320/8로 되돌림. 나머지 차이는 에디터 저장 형식(uid·unique_id)뿐. 같은 때 에디터가 다시 저장한 project.godot·wave 7개·combo_table·sfx library·main_theme는 기본값과 같은 값만 빠진 형식 차이라 되돌림(기본값이 나중에 바뀌면 데이터가 몰래 바뀌는 걸 막으려고).
- 확인: verify OK(139), 테스트 111개 통과, 아레나 스크린샷(1280×720, 1584×856).
- 리뷰: 병렬 Tween에 delay를 건 트윈의 시작값이 어긋날 수 있어 `.from()` 명시(적 떨림 2곳, 숫자 낙하 1곳) + 낙하 테스트. BurstEffect 자식 `is CPUParticles2D` 확인. 남은 경미: is_skill을 태그 유무로 판별(태그 없는 스킬이 생기면 평타로 취급 → 그때 SkillData에 필드).

### 2026-12-07 시점 결정 + ② 스킬 이펙트
- 결정: 3D 횡스크롤·벨트스크롤 전환을 검토한 뒤 탑다운 유지. 이유: 이펙트가 작은 건 ②를 아직 안 해서고, 벨트스크롤은 동작 그림 비용·수백 마리 적과 안 맞음·조작(클릭 이동·360도 조준) 전체 교체가 필요. 지금 작업은 지우지 않는다. ② + 점프·띄우기 스킬 뒤 F5로 판단, 그래도 아니면 벨트스크롤 시제품(2~3일, 새 브랜치)으로 비교. 점프·띄우기·공중 콤보는 주력이 아니라 "이런 조합도 가능하다" 수준. `D:\godot4-project\_assets_in`(저장소 밖, Quaternius 3D 캐릭터·애니메이션 CC0)은 2D에 쓰지 않음.
- 한 일(② 스킬 이펙트): `SkillEffects` 베기 부채꼴에 더하기 블렌드 빛 층(vertex_colors로 가운데 투명 → 날 끝 밝게) + 호에 넓은 흐린 빛 선(halo)·가는 흰 선(edge), 값은 @export. 그동안 안 쓰이던 `SkillData.effect_scene`을 `SkillCaster._hit_enemy`에서 EffectPool로 터뜨림(근접·원거리 공통). 새 파티클 씬 `fire_hit`(위로 솟는 불티)·`ice_hit`(튀고 떨어지는 조각)·`spark_hit`(빠른 전기 불꽃), 기존 burst_effect.gd 재사용, 색은 씬 color_ramp. 연결: 불 베기=불, 관통 검기(빙결)=얼음, 마법탄=번개. HUD `ComboFlash`(ColorRect): 콤보 ×1.5 이상 화면 번쩍(×3에서 가장 진함, 0.15초), 설정 흔들림 끄면 꺼짐. 콤보 글자 12~24px(전 10~20), 튀는 크기 1.8. 카메라 줌은 아레나=화면 크기라 규칙이 바뀌어 이번에 안 함(사용자 결정).
- 확인: verify OK(146), 테스트 111개 통과, 임시 씬 스크린샷으로 빛 번짐·불·얼음 확인(번개는 0.18초라 못 찍음, 임시 파일 삭제). 테스트 종료 때 ObjectDB 누수 경고는 변경 전에도 같음.
- 리뷰: 위반 없음. 경미 2건 고침(`glow_lighten` @export, 번쩍 배율 분모 0 방지).
- 다음 할 일: 점프·띄우기·공중 콤보 스킬(도약 베기, 띄우기, 공중 추가타 규칙).
- 막힌 점: 없음.

### 2026-12-07 불 스킬 화려하게 + 화상
- 사용자 요청: "속성이면 그 모양처럼(불이면 불 모양), 맞은 적은 타는 느낌". 결정: 진짜 화상 상태(틱 대미지), 불 먼저 → F5로 취향 확인 뒤 같은 방식으로 얼음·번개.
- 한 일: `shaders/flame_slash.gdshader`(blend_add, VERTEX ÷ radius로 위치, 노이즈가 바깥으로 흘러 가장자리가 불길처럼 날름, 날 끝 노랑·흰 → 주황 → 진한 빨강, 값은 uniform). `SkillData.slash_material`(비우면 단색), `SkillEffects._start_effect`가 재질 적용·ShaderMaterial이면 `radius` 넣음·재질 있으면 단색용 빛 층·호 선 숨김. `fire_slash.tres`에 재질(NoiseTexture2D 서브리소스)과 화상. `StatusEffect.Kind.BURN`(맨 뒤, .tres kind = 2), `StatusTracker`는 빙결 아니면 틱. `data/effects/burn.tres`(3초, 0.5초마다 × 0.15, 태그 "화상"). `StatusMarks.show_state(status, size)`로 바꿔 화상 불꽃(CPUParticles2D, 몸 둘레에서 위로)·몸 주황빛, 값은 @export. enemy.gd는 호출 3곳만(293줄 그대로, 분리 불필요).
- 알아낸 것: Polygon2D는 텍스처 없이는 UV를 셰이더에 안 넘김(그래서 VERTEX ÷ radius). 노드 modulate는 셰이더 결과 뒤에 또 곱해져서 셰이더에서 COLOR.a를 곱하면 두 번 흐려짐. 더하기 블렌드에서 intensity > 1이면 빨강이 잘려 하얗게·누렇게 바램.
- 확인: verify OK(147), 테스트 112개(화상 1개 추가), 셰이더 컴파일(shot), 임시 씬 스크린샷(아레나 바닥색)에서 불길 모양·적 머리 위 불꽃 확인(임시 파일 삭제).
- 리뷰: 위반 없음. 경미한 것 고침(화상 불꽃 수명·크기·색 @export, 셰이더 uniform 정리·노이즈 크기 uniform). 남김: `polygon[1]` 가드(호출부 항상 3점 이상), 같은 재질을 반지름 다른 스킬이 공유하면 마지막 값이 이김(지금은 불 베기만).
- 다음 할 일: F5로 불 확인 → 좋으면 얼음·번개 같은 방식 → 점프·띄우기·공중 콤보.
- 막힌 점: 없음.

### 2026-12-07 불 더 화려하게
- 사용자: ②·불 스킬 F5 확인 끝, "불꽃이 더 화려하면 좋겠다" → 네 가지 모두 선택.
- 한 일: 재질(불꽃) 부채꼴은 판정보다 1.4배 크게 그림(`SkillEffects.material_draw_scale`, 판정·대미지 그대로). `SkillData.swing_particles` + 새 `scenes/effects/fire_embers.tscn`(호를 따라 바깥으로 불티, DIRECTED_POINTS, 더하기 블렌드, 씬마다 하나 만들어 부채꼴 자식으로 다시 씀). `fire_hit.tscn` 불 폭발(불티 24개 + 큰 불덩이 Puff + 연기 Smoke, 더하기 블렌드). 화상 불꽃 키움(22개, 크기 3.5~6, 0.6초, 더하기 블렌드, 겹쳐 하얗게 타지 않게 시작 색을 낮춤).
- 확인: verify OK(148), 테스트 112개, 임시 씬 스크린샷(삭제).
- 리뷰: 연기 수명이 부모보다 길어 잘릴 수 있음 → Smoke explosiveness 1.0으로 고침. 남김: 화상 불꽃 비율 숫자 몇 개(0.7·0.3·spread 15 등) 코드에 있음, `skill_effects.gd` 305줄(300 초과) → 손 모션(`_hand_motion`·`_thrust`·`_to_rest`·`_rest`·raise/lower_weapon + Hand Motion export)을 `hand_motion.gd`로 분리 제안(사용자 결정 대기).
- 다음 할 일: F5로 불 확인 → 얼음·번개 같은 방식 → 점프·띄우기·공중 콤보.
- 막힌 점: 없음.

### 2026-12-07 불꽃 모양 다시
- 사용자 F5: "부채꼴 모양 그대로 불꽃이 나온다, 더 불 같은 모양". 원인: 셰이더가 부채꼴 면을 깎기만 해서 직선 변·중심 꼭짓점이 남고, 바깥이 가장 밝아 칠한 부채꼴처럼 보임.
- 한 일: `flame_slash.gdshader`를 다시 씀. 호를 따라 초승달 불 띠(양 끝 가늘게, half_angle로 각도 정규화) + 띠에서 바깥으로 노이즈 두 겹 불 혀(끝은 조각나게 breakup) + 뿌리가 가장 뜨겁고(흰·노랑) 끝은 주황 → 빨강. 값은 uniform(band_radius·tongue_*·breakup 등). `SkillEffects`가 `half_angle`(polygon[1] 각도)도 넣음(+1줄).
- 확인: verify OK, 테스트 112개, 셰이더 컴파일(shot), 임시 씬 스크린샷(삭제). 리뷰 생략(셰이더 모양 + 1줄).
- 다음 할 일: F5로 불 모양 확인 → 얼음·번개.

### 2026-12-07 얼음·번개 화려하게 + 감전
- 사용자: 불 F5 확인 끝("좋다") → 얼음·번개 같은 방식, 번개는 감전 상태 추가(사용자 선택).
- 한 일(얼음, E 관통 검기): 새 투사체 `frost_wave.tscn`(결정 칼날·조각·흰 심·더하기 빛, 뒤로 서리 가루 꼬리. 검기와 같이 쓰던 sword_wave 대신, `piercing_wave.tres`만 교체). `ice_hit.tscn` 파편 크게 + 서리 연기(Mist, 둥근 GradientTexture2D로 부드럽게). 빙결된 적 몸에 서리 가루(`StatusMarks`).
- 한 일(번개, W 마법탄): 새 `scenes/effects/lightning_arcs.gd`(LightningArcs: 지그재그 Line2D 줄기, 넓은 흐린 선+가는 밝은 선, flicker마다 set_point_position으로 다시 뽑음, duration 0 = 계속). `magic_bolt.tscn`에 빛·작은 번개·전기 꼬리. `spark_hit.tscn` 번개 줄기 4개 + 번쩍(둥근 텍스처) + 불꽃. `BurstEffect`가 restart()/stop() 있는 자식도 같이 터뜨리고 끔.
- 감전: `StatusEffect.Kind.SHOCK`(=3), `data/effects/shock.tres`(0.6초, 태그 "감전"), 마법탄에 연결. `StatusTracker.stunned()`. 감전 중 Enemy는 attacker.update를 건너뜀(speed_scale 0은 `windup_time / speed_scale`가 0으로 나뉘어서 안 씀), 걸릴 때 예고 끊기, 멈춘 돌진은 접촉 대미지 없음(리뷰가 찾은 버그). 감전된 적: 노란빛 + 몸에서 번개 줄기. 몸 색 우선: 감전 > 빙결 > 화상.
- 그 밖: `Projectile.launch`가 자식 CPUParticles2D를 restart(풀 재사용 때 옛 자리 꼬리 입자 안 남게). `StatusMarks._make_aura`로 불꽃·서리 공용.
- 확인: verify OK(151), 테스트 113개(감전 1개 추가), 임시 씬 스크린샷(삭제).
- 리뷰: 위반 1(감전 중 돌진 접촉 대미지·예고 연출 어긋남) 고침. 남김: 이펙트 모양 상수 몇 개(번개 길이 0.6~1, 서리 크기 1.5~2.5 등), 마법탄 연타·관통으로 보스도 연속 경직 가능(밸런스, F5에서 판단 → shock.tres duration).
- 다음 할 일: F5 확인 → 시작 칸 베기 하나로 되돌림 → 점프·띄우기·공중 콤보.
- 막힌 점: 없음.

### 2026-12-07 기획 기록 + 다른 PC 이어 하기 정리
- 얼음·번개 F5 확인 끝("괜찮음"). 사용자 기획 제안(스킬 드랍·조합·속성 5개·속성 분리)을 검토해 GDD "미정 항목 → 스킬 획득·속성 개편(검토 중)"에 표로 기록, 다음 할 일 2번에 넣음(속성 분리 + 드랍 먼저, 조합·바람·땅은 데모 이후).
- "현재 상태"를 다른 PC에서도 이어 할 수 있게 다시 씀: 맨 위 "다른 PC에서 이어 할 때", 작업 방식에 Claude 메모리에만 있던 규칙(한국어만·추측 표시·F5 경로·커밋 제외 파일 알리기·하네스 모델·이펙트 확인 요령) 옮김, 사람이 할 일(PC 옮기기 전 커밋·푸시, Viewport 640×360 건드리지 않기).
- 시험용 시작 칸을 베기 하나로 되돌림(`run_default.tres`).

## 2026-12-07 (점프·띄우기·공중 콤보)
- 한 일: 도약 베기(`leap_slash.tres`, Action LEAP = 돌진 이동 재사용 + 몸·칼만 sin 포물선, 착지 때 주변 원 판정·충격파·`landing_dust.tscn` 먼지, 나는 동안 적 몸 통과), 띄우기(`launch_slash.tres` + `airborne.tres` 공중 상태 1초 = 경직 + StatusMarks가 적 몸을 띄웠다 떨어뜨림), 콤보 규칙 공중 → * ×1.3, 공중 → 도약 ×1.5(`combo_table.tres` air1·air2). StatusTracker `time_left()`, 경직 중 적 걷기 흔들림 멈춤. 테스트 115개 통과, verify OK, 스크린샷 확인. 리뷰 경미 4건 반영(사망 때 도약 끊기, 공중 끝/사망 때 몸 높이 0, 재시작 판정을 시각 기준으로, 하드코딩 값 @export).
- 다음 할 일: F5 확인(F5 모음 항목). 시작 칸 되돌리기. 탑다운 유지 판단.
- 막힌 점: 없음. skill_effects.gd는 이번에 안 건드려 분리 안 함.

## 2026-12-07 (띄우기 보완 + 클리어 지연)
- 한 일: F5 피드백 반영. 공중 표시를 키움(StatusMarks: 높이 18→30, 몸 25도 기울기, 그림자 가로 0.55배·투명도 0.5, 모두 @export, enemy.tscn에 shadow 연결). Arena가 마지막 적이 죽은 뒤 clear_delay(0.5초) 뒤에 wave_cleared를 보냄(사망 연출이 끝나기 전에 선택 창이 뜨던 문제. 원인 추정: 선택 창이 뜨며 트리가 멈춰 사망 축소가 멈춘 채 보임). verify OK, 테스트 115개, 스크린샷 확인.
- 다음 할 일: F5 확인, 시작 칸 되돌리기.

## 2026-12-07 (스킬 획득·속성 개편 1단계 A: 속성 분리)
- 결정(사용자, GDD 기록): 속성은 칸마다 하나, 속성 룬도 드랍, 드랍은 바닥에서 줍기(엘리트·보스 확정, 일반 낮은 확률) → 가방 → 웨이브 사이에 끼움, 레벨업 카드는 그대로. 1단계를 A·B·C로 나눔.
- 한 일: `ElementData`(resources/element_data.gd: tag·color·effects·slash_material·swing_particles·hit_effect) + `data/elements/fire·water·lightning.tres`. SkillData에서 effect_scene·slash_material·swing_particles를 빼고 `element` + `combo_tags()`·`color()`·`with_element()`. SkillCaster·SkillEffects·UI 3곳이 이 함수를 씀. 불 베기 = 베기 + 불, 마법탄 = 번개(스킬 태그 없음), 관통 검기 = 베기 + 물(새로 물 상성). tests/test_element.gd 5개, 총 120개 통과, verify OK, 스크린샷(불 베기 그대로, 회전 + 불 룬은 색·불티만) 확인. 리뷰 위반 없음.
- 알아 둘 것: 불꽃 셰이더는 앞 베기(STRIKE 부채꼴)에만 나옴. 회전·내려찍기·투사체는 속성 색·상태 효과·타격 이펙트만 바뀜(마법탄 번개 줄기·관통 검기 얼음 모양은 투사체 씬에 고정). 속성별 소리 없음(스킬 소리 그대로). 공유 ShaderMaterial에 radius를 매번 씀 → 같은 재질 스킬이 동시에 휘두르면 덮어쓸 수 있음(지금은 하나라 영향 없음). 모두 C(장착 화면) 뒤 F5에서 어색하면 손봄.
- 다음 할 일: B 드랍·줍기·가방.

## 2026-12-07 (스킬 획득·속성 개편 1단계 B: 드랍·줍기·가방)
- 결정(사용자, GDD 기록): 룬과 스킬을 따로 드랍해 가방에 함께 담음(나중 조합 3종 모두 가방에서). 진짜 무기는 드랍에 넣지 않음. 조합에 레벨 조건 없음. 레벨업은 강화만으로(C와 함께). 칸이 다 찼을 때 주운 스킬은 가방 → C에서 교체.
- 한 일: `Events.enemy_died(data, at)`로 바꾸고 `loot_dropped`·`loot_picked` 추가. RunManager가 `Loot.roll`(scripts/loot.gd 순수 함수, tests/test_loot.gd 4개)로 드랍을 정하고 가방(`_bag`, 판 안에서만)에 담음. Arena가 `Pickups` 아래에 `scenes/arena/pickup.tscn`을 놓고, 클리어 지연이 끝날 때 남은 것을 자동으로 주움. 드랍 데이터: EnemyData.drop_chance(엘리트 1, 보스 0), RunData.drop_runes(불·물·번개)·rune_drop_ratio 0.6. 불 베기를 skill_pool에서 빼고(파일·세이브 호환 유지, 해금 비용 0이었음), SkillData.title() = 룬 이름 + 스킬 이름을 UI 4곳에 씀. 테스트 124개 통과, verify OK, 스크린샷 확인, 리뷰 위반 없음.
- 알아 둘 것: 바닥에 있는 아직 안 주운 스킬은 중복 방지에서 빠짐(shortcut 주석). 패배하면 가방은 사라짐(판 안 데이터). 일반 적 드랍률이 시험용 50%.
- 다음 할 일: F5 확인 → drop_chance 0.05로 되돌림 → C 웨이브 사이 장착 화면 + 레벨업 강화만.

## 2026-12-07 (클리어 때 아이템 빨아들이기 + HUD 가방 칸)
- 계기(F5 피드백): 마지막 적 뒤 바닥에 아이템이 남아도 다음 창이 떠서 "먹었나?" 헷갈림, 먹은 아이템을 볼 곳이 없음.
- 정의(사용자 승인): 마지막 적 사망 → clear_delay(0.5초) → 남은 아이템이 시차(0.08초)를 두고 플레이어에게 빨려 옴(0.4초, 따라감) → 닿으면 획득 글자 → 다 들어오고 0.3초 뒤 wave_cleared(레벨업·다음 창). 남은 게 없으면 바로. 가방은 전투 중 HUD 칸에 개수만, 목록은 C 화면.
- 한 일: Pickup.fly_to, Arena._gather_pickups(일시정지 중 안 흐르는 타이머), Events.bag_changed(RunManager가 판 시작·주울 때), SkillSlotBar 가방 칸(개수 + 톡 튐), HUD 연결. 리뷰 4건 반영(타이머 일시정지, 밟기와 빨려 오기 겹침 Tween kill, 사라진 플레이어 확인, 칸 다시 만들 때 Tween kill). 테스트 124개, verify OK, 스크린샷 확인.
- 다음 할 일: F5 확인 → drop_chance 0.05로 되돌림 → C.

## 2026-12-07 (스킬 획득·속성 개편 1단계 C: 정비 화면 + 레벨업 강화만)
- 한 일: `scripts/loadout.gd`(Loadout.equip: 룬은 스킬이 있는 칸에만, 바뀐 룬·스킬은 가방으로, 칸은 복사본) + tests/test_loadout.gd 6개. `scenes/ui/loadout_screen.tscn/.gd`(정비: 칸 5개, 가방 목록, 고르면 금테, 칸 누르면 끼움, 다음 웨이브). RunManager가 레벨업 뒤 가방이 있으면 게임을 멈추고 `loadout_offered` → `loadout_closed` 결과로 칸·가방 교체. 레벨업은 `RunData.level_up_new_skills = false`로 강화만. `RunData.start_bag`(시험용 불 룬·물 룬·회전 베기). 테스트 130개, verify OK, 스크린샷 확인. 리뷰: 하드코딩 3건 @export로.
- 알아 둘 것: 칸을 바꾸면 그 칸의 남은 쿨타임은 새 스킬이 이어받음(기존 칸 규칙). 빠진 스킬의 강화 횟수는 id로 남아 다시 끼우면 이어짐. 정비 화면은 Esc 일시정지 불가(레벨업 화면과 같음). 룬을 칸에서 빼기만 하는 기능, 버리기는 없음.
- 다음 할 일: F5 확인 → start_bag 비우기 → 스킬이 충분히 모이는지 보고 드랍 조정.

## 2026-12-07 (속성 반응: 증기 폭발·감전 확산·융해)
- 한 일: `ReactionRule`(resources/reaction_rule.gd: 상태 태그 + 공격 태그 → 배율, 상태 지우기, 주변 반지름·대미지 비율·상태, 이펙트, 글자 색) + `Reactions.find/multiplier`(scripts/reactions.gd) + ComboTable.reactions. combo_table.tres에 3개: 증기 폭발(화상 → 물, 반지름 40, 주변 ×0.8, 화상 꺼짐, `scenes/effects/steam_burst.tscn`), 감전 확산(빙결 → 번개, 반지름 50, 주변 감전), 융해(빙결 → 불, ×2, 빙결 꺼짐). SkillCaster._hit_enemy가 반응을 찾아 배율에 곱하고, 상태 효과 전에 `_react`(근접·원거리 공용). 주변 대미지는 콤보·반응을 다시 거치지 않음(연쇄 없음), 흔들림은 평타 값. StatusTracker.remove_tag, Enemy.remove_status, Events.reaction_triggered → ComboPopups 큰 이름 글자. tests/test_reactions.gd 6개 + remove_tag 1개, 총 137개 통과, verify OK, 스크린샷 확인, 리뷰 위반 없음.
- 알아 둘 것: 맞은 적이 그 타격으로 죽어도 반응은 터짐(의도). 한 타격에 반응 둘이 겹치면 글자가 겹칠 수 있음(드묾). enemy.gd 301줄.
- 다음 할 일: F5 확인 → 시작 칸 되돌리기 → enemy.gd 분리 제안.

## 2026-12-07 (enemy.gd 분리 + ③ 내 움직임)
- 한 일: 적 코드 애니메이션(번쩍임·흔들림·찌그러짐·사망 축소·걷기 통통)을 `scenes/enemies/enemy_animator.gd`(EnemyAnimator, enemy.tscn의 Animator 노드)로 옮김. enemy.gd 301 → 약 237줄, 동작 같음(스크린샷 확인). `scenes/player/player_motion_fx.gd`(PlayerMotionFx, player.tscn의 MotionFx): 회피 잔상(Visual 복사본 4개 돌려 쓰기, 0.045초 간격, 0.25초에 사라짐, 몸 재질은 빼서 피격 번쩍임이 안 번짐), 걸을 때 `scenes/effects/run_dust.tscn` 먼지(0.22초 간격, 이펙트 풀), 공격·스킬 때 몸이 조준 쪽 2.5px 나갔다 옴(도약 시작 때 끊음). 테스트 137개, verify OK, 스크린샷(잔상) 확인, 리뷰 위반 없음.
- 다음 할 일: F5 확인 → ④ UI 반응.

## 2026-12-07 (④ UI 반응)
- 한 일: `autoload/button_feel.gd`(ButtonFeel, project.godot autoload 추가): 씬에 들어오는 모든 버튼에 눌림(0.92배)·뗌(튕김) Tween, 레벨업 카드 hover와 같은 Tween 칸 공유, 쉬는 크기는 meta "rest_scale". `scenes/ui/light_rays.gd`(LightRays: _draw 삼각형 12개, 회전, 숨겨지면 멈춤) + 레벨업 화면 Rays·Flash 노드와 _play_flash. 결과 화면 _count_up(0.8초). 테스트 137개, verify OK, 스크린샷(빛줄기) 확인. 리뷰 3건 반영(다시 붙을 때 중복 연결 막기, 카드 hover 크기 유지, 숨겨진 빛줄기 처리 멈춤).
- 다음 할 일: F5 확인 → 아레나 배경·조명.
