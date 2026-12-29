# 홍보 계획 (맨 마지막 작업)

2026-12-28 사용자 결정: 개발과 F5 확인이 모두 끝난 뒤에 한다. 목표는 익명 커뮤니티 2~3곳에서 솔직한 반응을 받고, 이 게임을 더 다듬을지 정하는 것이다.
글은 사용자가 직접 올린다. itch 페이지 입력값은 `docs/itch_page.md`, 소개글 원본은 `docs/store.md`.

## 순서

1. [x] 남은 개발과 F5 확인을 끝낸다.
2. [x] (0.3.0) 웹 빌드를 새로 만들어 브라우저에서 한 판 해 본다(속도, 소리, 저장, 탭을 벗어나면 멈추는지).
3. [x] (0.3.0) 스크린샷과 움짤을 **영어 화면**으로 새로 만든다(아래 목록).
4. [x] (0.3.0, 2026-12-29 올림) itch 페이지를 고친다(글은 `docs/itch_page.md`에 준비됨): 새 그림, 무한 모드 소개, 맨 아래에 질문 2개, 패치 노트.
5. [ ] 새 빌드를 올리고 다른 브라우저(로그인 안 한 상태)에서 확인한다.
6. [ ] Reddit 계정을 미리 만들어 며칠 동안 다른 사람 게임 2~3개에 댓글을 남긴다. 새 계정의 글은 걸러질 수 있다.
7. [ ] itch 게시판이나 디시에 먼저 올린다. 반복해서 나오는 지적을 고친다.
8. [ ] Reddit r/playmygame에 올린다. 올리기 전에 그곳 규칙(제목 형식, flair, AI 사용을 밝혀야 하는지)을 읽는다.
9. [ ] 2주 뒤 itch Analytics를 보고 아래 기준으로 정한다.

## 영어 스크린샷과 움짤

전 세계 대상이라 글자가 보이는 그림은 모두 영어로 찍는다(설정 → 언어 → English). 디시 글도 같은 움짤을 쓴다.

| 그림 | 내용 |
| --- | --- |
| 커버 630×500 | 전투 장면 + 제목. 제목 글자만 있는 그림은 쓰지 않는다 |
| 스크린샷 1 | 반응이 터지는 전투(예: Melt ×2) |
| 스크린샷 2 | 보스전 |
| 스크린샷 3 | 장착 화면의 콤보 미리보기("After Q: …") |
| 스크린샷 4 | 다른 지역의 전투(지형이 보이게) |
| 스크린샷 5 | 결과 창의 판 요약 |
| 움짤 10~15초 | 얼음 스킬로 빙결 → 불 스킬로 융해 → 띄우기 → 공중에서 마무리. 배율 글자가 보이게 |

- 움짤(`builds/dist/itch/`, git 제외, 영어 화면 640×360, 초당 20장): `en_gif_1_boss.gif` = 10단계 보스를 콤보로 잡고 클리어 화면까지 7초, `en_gif_2_battle.gif` = 22단계 전투 9초. Claude가 자동 조작(진짜 입력만)으로 찍었다. 직접 플레이한 장면이 더 좋으면 Win + G로 녹화하고 ScreenToGif로 자른다.
- 가짜 화면은 만들지 않는다. 실제 게임 화면만 쓴다.

## 실제 게임 정보 (글을 고칠 때 기준)

처음 받은 초안에는 없는 기능이 있어 아래에 맞게 고쳤다(점프, 타이밍 보너스, 공격 버튼으로 스킬이 차례로 나가는 방식은 없음).

- 조작: 좌클릭 이동 · 우클릭 회피 · Space 평타 · Q/W/E/R/F 스킬 · 마우스 조준. 설정에서 키보드 이동(WASD)으로 바꿀 수 있다. 게임패드 지원.
- 콤보: 같은 적에게 3초 안에 이어 맞힌 스킬의 순서로 배율이 정해진다(베기 → 찌르기 ×1.5, 반대는 ×0.7). 빙결된 적에게 불은 ×2. 순서가 맞으면 나머지 스킬 쿨타임이 30% 줄고(1초에 한 번), 지금 이어지는 칸은 금색으로 빛난다.
- 무기마다 추천 순서가 다르다. 무기 6종(기본 3종 + 합성 무기 3종).
- 한 판 10~20분. 모드 셋: 단계, 무한, 보스 러시. 한국어·영어.

## 글

`[LINK]`와 `[GIF]`만 바꾼다(움짤은 `en_gif_1_boss.gif`부터 쓴다). 올리기 직전에 위 게임 정보가 그대로인지 다시 본다.

### 1. Reddit r/playmygame

제목: `[Free][Web] Strikeweave - a top-down action roguelite where the order of your skills decides your damage`

```
Hi! I'm a solo dev and this is my first game, made with Godot 4.

Strikeweave is a top-down action roguelite. One run takes about 10-20 minutes.
You equip five skills, and the order you land them on an enemy decides the damage.
Slash into thrust hits for x1.5. Do it backwards and you only get x0.7.
Freeze an enemy, then hit it with fire, and it melts for double damage.
The right order also cuts your other cooldowns, and the slots that combo next glow gold, so you can keep a chain going.

[GIF]

Play in your browser (free): [LINK]

Controls (can be changed in Settings):
- Left click: move / Right click: dodge
- Mouse: aim
- Space: basic attack
- Q W E R F: skills
- Prefer WASD? Switch to keyboard movement in Settings. Gamepads work too.

I'd love honest feedback, especially:
1. Did you want to play another run? Why or why not?
2. Where did it feel boring or confusing?

Thanks for playing!
```

한글 뜻:

```
안녕하세요! 1인 개발자이고, Godot 4로 만든 첫 게임이에요.

Strikeweave는 탑다운 액션 로그라이트예요. 한 판은 10~20분 정도예요.
스킬 다섯 개를 끼우고, 적에게 맞히는 순서가 대미지를 정해요.
베기 다음에 찌르기는 1.5배, 거꾸로 하면 0.7배예요.
적을 얼린 뒤 불로 치면 녹으면서 대미지가 두 배예요.
순서를 맞추면 다른 스킬 쿨타임도 줄고, 다음에 이어지는 칸이 금색으로 빛나서 콤보를 계속 이을 수 있어요.

[움짤]

브라우저에서 무료로 플레이: [링크]

조작 (설정에서 바꿀 수 있어요):
- 좌클릭 이동 / 우클릭 회피
- 마우스 조준
- Space 평타
- Q W E R F 스킬
- WASD가 편하면 설정에서 키보드 이동으로 바꾸세요. 게임패드도 돼요.

솔직한 피드백 부탁드려요. 특히:
1. 한 판 더 하고 싶었나요? 이유는요?
2. 어디서 지루하거나 헷갈렸나요?

플레이해 주셔서 감사합니다!
```

### 2. itch.io 커뮤니티 게시판

제목: `Strikeweave - order is damage: a free action roguelite you can play in your browser`

```
Strikeweave is a free top-down action roguelite made solo in Godot 4.

- Five skills, and the order you land them decides the damage
- The right order cuts your other cooldowns, so good chains keep going
- Slot runes to add elements and set off 24 reactions
- Three modes: Stage, Endless and Boss Rush, plus optional quests
- About 10-20 minutes per run, playable in your browser

[GIF]

[LINK]

This is my first release, so any feedback helps a lot.
What made you stop playing, and what made you want to keep going?
```

한글 뜻:

```
Strikeweave는 Godot 4로 혼자 만든 무료 탑다운 액션 로그라이트예요.

- 스킬 다섯 개, 맞히는 순서가 대미지를 정해요
- 순서를 맞추면 다른 스킬 쿨타임이 줄어 콤보가 이어져요
- 룬을 끼워 속성을 더하고 24가지 반응을 터뜨려요
- 모드 셋: 단계, 무한, 보스 러시. 골라서 하는 의뢰도 있어요
- 한 판 10~20분, 브라우저에서 바로 플레이

[움짤]
[링크]

첫 출시작이라 어떤 피드백이든 큰 도움이 돼요.
어디서 그만두고 싶었는지, 무엇 때문에 계속하고 싶었는지 알려 주세요.
```

### 3. 디시 인디게임 갤러리

제목: `혼자 만든 첫 겜인데 냉정하게 평가 좀 해주셈`

```
고도엔진4로 혼자 만든 첫 겜임
퀄은 너무 기대하지 마셈

장르는 탑다운 액션 로그라이트고
스킬 5개 끼워서 어떤 순서로 때리냐에 따라 딜이 달라지는 겜임
베기 다음에 찌르기 넣으면 1.5배인데 거꾸로 하면 0.7배로 깎임
적 얼려놓고 불 꽂으면 2배 터짐
순서 맞추면 다른 스킬 쿨도 줄어서 계속 이어짐 다음에 뭐 쓸지는 금색으로 빛남

[움짤]

브라우저에서 바로 됨 설치 필요 없음 공짜임
[링크]

조작
좌클릭 이동 / 우클릭 회피 / 마우스 조준 / 스페이스 평타 / QWERF 스킬
WASD 파는 설정에서 키보드 이동으로 바꾸면 됨 패드도 됨

욕해도 되니까 솔직하게만 말해주셈
1. 한 판 더 하고 싶었음?
2. 어디서 노잼이었음?

보고 고쳐보려고 함 ㅇㅇ
```

## 반응 보기

- 댓글에는 반박하지 않고 고맙다고만 답한다. 여러 명이 말한 지적만 적어 둔다.
- 기대치: 잘 되면 조회 수십~수백, 댓글 몇 개. 묻힐 수도 있다.

| 2주 뒤 결과 | 할 일 |
| --- | --- |
| 한 판 더 했다는 사람이 있다 | 그 사람들이 좋아한 부분을 키우고 Steam을 준비한다 |
| 조회는 있는데 반응이 차갑다 | 공통 지적 1~2개만 고쳐 보거나, 정리하고 다음 게임으로 간다 |
| 조회가 거의 없다 | 노출 문제다. 움짤과 제목을 바꿔 1주 뒤 한 번 더 올린다 |

## 지금 상태

- itch.io 검색: 이름을 정확히 쳐도 첫 줄에 안 나온다(2026-12-28 사용자 확인). 검색 대신 링크로 사람을 데려온다.
