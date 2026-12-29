# itch.io 페이지 입력값

itch.io "Edit game" 화면에 위에서부터 그대로 옮겨 넣는다. 소개글 원본은 `docs/store.md`. 그림은 `builds/dist/itch/`(git 제외, 다시 만들 때는 게임 화면을 찍어서 만든다).

## 다시 올리는 순서 (0.3.1)

1. itch.io → Dashboard → Strikeweave → **Edit game**
2. **Uploads**: 새 `builds/dist/strikeweave-web.zip`을 올리고 "This file will be played in the browser"를 체크한다. 새 `builds/dist/strikeweave-win.zip`을 올리고 Windows를 체크한다. 둘 다 올라간 것을 확인한 뒤 옛 파일 두 개를 지운다.
3. (0.3.1은 그대로라 건너뜀) **Description**: 아래 "Description" 전체로 바꿔 붙인다.
4. (0.3.1은 그대로라 건너뜀) **그림**: Cover image를 `builds/dist/itch/en_cover_630x500.png`로 바꾸고, 옛 Screenshots를 지운 뒤 `en_1_melt.png`부터 `en_6_look.png`까지 순서대로 올린다.
5. (0.3.1은 그대로라 건너뜀) **AI generation disclosure**: Sound도 체크한다(배경 음악을 AI가 쓴 코드로 만들었다).
6. **Save** → **View page**에서 브라우저로 한 판 해 본다. 메뉴 왼쪽 아래에 "버전 0.3.1"이 보여야 한다. 옛 버전이 보이면 Ctrl + F5로 새로 고친다.
7. 잘 되면 **Devlog → Post to devlog**에 `docs/patch_0.3.1.md`를 붙인다. **Save를 누르면 바로 공개되니** 게임 파일을 확인한 뒤 마지막에 한다.

브라우저 세이브는 이어지는 것이 정상이지만, 올리기 전에 직접 하던 세이브가 있으면 6번에서 그대로 있는지 본다.

## 기본

| 칸 | 값 |
| --- | --- |
| Title | Strikeweave |
| Project URL | strikeweave (itch가 `<계정>.itch.io/strikeweave`로 만든다) |
| Short description or tagline | Order is damage. Chain skills and elements in the right order. |
| Classification | Games |
| Kind of project | HTML |
| Release status | In development |
| Pricing | No payments |

## Uploads

| 파일 | 설정 |
| --- | --- |
| `builds/dist/strikeweave-web.zip` | "This file will be played in the browser" 체크 |
| `builds/dist/strikeweave-win.zip` | Windows 체크 |

## Embed options

| 칸 | 값 |
| --- | --- |
| Embed in page | Manually set size: 1280 × 720 |
| Mobile friendly | 끔 (마우스·키보드 또는 패드 필요) |
| Automatically start on page load | 끔 |
| Fullscreen button | 켬 |
| Enable scrollbars | 끔 |
| SharedArrayBuffer support | 끔 (단일 스레드 빌드) |

## Description (아래 전체를 붙여 넣는다)

**Order is damage.** Strikeweave is a hands-on top-down action roguelite. There is no auto-attack: you move and aim with the mouse (or a gamepad) and fire five skills in the order you choose.

> 🎮 **Free demo** · Korean / English · Mouse + keyboard or gamepad · One run takes 10–20 minutes

**Chain your skills.** Hit the same enemy with skills in quick succession and the tags of the previous and next skill decide the multiplier. Slash into pierce hits hard, the reverse is weak, and ice into fire doubles your damage. Land the right order and your other skills come back 30% sooner, so a good chain keeps going. Gold slots show what combos next. How you order your five skill slots is the heart of the game.

**Element matchups multiply on top.** A skill's element comes from the rune slotted into it. Enemies can carry elements too: match well and you deal more, match badly and you deal less. Runes also add status effects such as burn, poison and shock. Order and matchup multiply together, so picking runes and filling slots is part of your build.

**Elements chain.** Burn then wind ignites, frozen then earth shatters, shocked then water conducts. Every status-and-element pair has its own reaction, and fused runes count as both of their elements.

**A different battlefield per zone.** Fire, water, lightning, poison, earth and wind zones reshape the fight with terrain: fire burns, poison stacks, wind pushes you around. It works on enemies too, so drive them into it, or slam them into a pillar to stun them. Monsters and bosses in a zone take on its element.

**Growth happens between runs.** There is no in-run leveling. Runes, skill shards, accessories and currency go into permanent weapon and skill upgrades, fusing two unlocked skills into a new one, rune fusion and slot setup. Raise two weapons far enough and you can fuse them into a new weapon.

**Three ways to play.** In Stage mode each weapon clears stages one by one against stronger enemies and bosses. Endless mode keeps the stages coming with no breaks: see how deep you can go. In Boss Rush you take down six bosses back to back, and every win opens a new Awakening level with fiercer bosses and new rules. Before a Stage or Endless run you can also pick a quest for an extra reward.

**Things to collect.** Boss-only trophy accessories and skill shards, fixed-element skills, and cloaks and weapon looks earned only through achievements. Looks are cosmetic and never change your stats.

### Controls

| Input | Action |
| --- | --- |
| Left click | Move |
| Right click | Dodge (brief invulnerability) |
| Space | Basic attack (hold to repeat) |
| Q / W / E / R / F | Skills |
| Esc | Pause |
| Gamepad | Left stick move · Right stick aim · RT attack · RB dodge · X/Y/B/A/LB skills · Start pause |

Keys and buttons can be remapped in Settings. A color-blind mode is included.

### Tell me what you think

Did you want to play another run? Where did it feel boring or confusing? A short comment helps a lot.

### Windows download

Windows may show "Windows protected your PC" because the game is not code-signed. Click **More info → Run anyway**. Saves are stored in `%APPDATA%\strike-weave`.

The browser version saves in your browser's storage. Clearing site data resets your progress.

---

## 한국어

**순서가 곧 대미지.** Strikeweave는 직접 조작하는 탑다운 액션 로그라이트입니다. 자동 공격은 없습니다. 마우스(또는 패드)로 움직이고 조준하며, 스킬 다섯 개를 내가 정한 순서로 씁니다.

> 🎮 **무료 체험판** · 한국어 / 영어 · 마우스+키보드 또는 패드 · 한 판 10~20분

**순서가 대미지를 만든다.** 같은 적에게 짧은 시간 안에 스킬을 이어 맞히면, 앞 스킬과 뒤 스킬의 태그 조합에 따라 대미지가 크게 늘거나 줄어든다. 베기 다음에 찌르기는 강하고, 반대로 하면 약하다. 얼음 다음에 불은 두 배다. 순서를 맞추면 나머지 스킬의 쿨타임도 30% 줄어 콤보가 계속 이어진다. 지금 이어지는 칸은 금색으로 빛난다. 쿨타임이 있는 스킬 다섯 칸을 어떤 순서로 쓸지가 이 게임의 핵심이다.

**속성 상성이 한 번 더 곱해진다.** 스킬의 속성은 룬에서 온다. 적도 속성을 가질 수 있고, 맞는 속성으로 치면 대미지가 오르고 틀리면 줄어든다. 속성 룬은 화상, 독, 감전 같은 상태 효과도 건다. 순서 배율과 상성 배율이 곱해지니, 룬을 고르고 칸을 채우는 것까지가 빌드다.

**속성이 이어진다.** 화상 걸린 적을 바람으로 치면 발화, 빙결된 적을 땅으로 치면 파쇄, 감전된 적을 물로 치면 전도. 상태와 속성의 짝마다 반응이 있어서 스킬과 룬을 어떻게 이어 쓸지가 곧 빌드다. 합성 룬은 재료 속성 둘 모두로 반응한다.

**지역마다 다른 전장.** 불, 물, 번개, 독, 땅, 바람 지역이 있고 지형이 전투에 영향을 준다. 불 지형은 태우고, 독 지형은 겹겹이 쌓이고, 바람 지형은 밀어낸다. 지형은 적에게도 통하니 몰아넣거나, 기둥에 세게 밀어 기절시킬 수 있다. 지역의 몬스터와 보스는 그 속성을 띤다.

**성장은 판 밖에서.** 판 안에서 레벨업은 없다. 얻은 룬, 스킬 조각, 장신구, 재화로 무기와 스킬을 강화하고, 해금한 스킬 둘을 조합하고, 룬을 합성하고, 스킬 칸을 짠다. 무기 둘을 충분히 키우면 둘을 합친 합성 무기가 열린다.

**세 가지 도전.** 단계 모드에서는 무기마다 단계를 하나씩 깨며 점점 강한 적과 보스에 도전한다. 무한 모드에서는 쉬지 않고 이어지는 단계를 어디까지 내려갈 수 있는지 겨룬다. 보스 러시에서는 보스 여섯을 연달아 쓰러뜨리고, 이길 때마다 열리는 각성 단계에서 더 사나워진 보스와 새 규칙에 맞선다. 단계·무한 모드는 시작 전에 의뢰를 골라 추가 보상을 노릴 수 있다.

**모으는 재미.** 보스만 떨구는 전리품 장신구와 스킬 조각, 속성이 정해진 고유 스킬, 업적을 달성해야만 얻는 망토와 무기 모양이 있다. 외형은 겉모습만 바꾸고 능력치에는 영향을 주지 않는다.

### 조작

좌클릭 이동 · 우클릭 회피 · Space 평타(누르고 있으면 연속) · Q W E R F 스킬 · Esc 일시정지. 패드도 지원하며, 키와 버튼은 설정에서 바꿀 수 있습니다. 색약 모드가 있습니다.

### 의견을 들려주세요

한 판 더 하고 싶었나요? 어디서 지루하거나 헷갈렸나요? 짧은 댓글도 큰 도움이 됩니다.

### Windows 다운로드

서명되지 않은 실행 파일이라 "Windows의 PC 보호" 창이 뜰 수 있습니다. **추가 정보 → 실행**을 누르세요. 세이브는 `%APPDATA%\strike-weave`에 저장됩니다. 웹 버전은 브라우저 저장소에 저장되어, 사이트 데이터를 지우면 진행이 초기화됩니다.

---

Made solo by bigStar with Godot 4, with the help of generative AI for code, text, in-engine graphics and music. Music: original, synthesized in code. Sound effects: Kenney (CC0). Font: Nanum Gothic (SIL OFL 1.1). Full credits are in `CREDITS.txt` inside each download.

## 나머지 칸

| 칸 | 값 |
| --- | --- |
| Genre | Action |
| Tags | action, roguelite, top-down, combo, boss-rush, minimalist, singleplayer, offline (itch는 최대 10개) |
| App store links | 비움 |
| Custom noun | 비움 |
| Download & install instructions | 위 "Windows download" 문단과 같은 내용 |
| Community | Comments (데모 피드백 받기) |
| Visibility | 처음에는 Draft, 확인 후 Public |

### Metadata (More information)

| 칸 | 값 |
| --- | --- |
| Platforms | Windows, HTML5 |
| Languages | English, Korean |
| Inputs | Keyboard, Mouse, Xbox controller, Playstation controller |
| Accessibility | Color-blind friendly, Configurable controls |
| Average session | About a half-hour |
| Made with | Godot |
| AI generation disclosure | **Yes** (생성형 AI를 써서 만들었다고 표시, 2026-12-22 결정). 항목: Code, Text and dialogue, Graphics(그림을 그리는 코드도 AI로 작성). Sound(배경 음악 8곡을 AI가 쓴 코드로 합성, 효과음은 Kenney CC0) |

## 그림 (`builds/dist/itch/`)

| 파일 | 칸 |
| --- | --- |
| `en_cover_630x500.png` | Cover image |
| `en_1_melt.png` → `en_2_boss.png` → `en_3_loadout.png` → `en_4_staff.png` → `en_5_menu.png` → `en_6_look.png` | Screenshots(이 순서) |

0.3.0 영어 화면(2026-12-29 다시 찍음, 1280×720). 실제 게임을 자동 조작으로 플레이하며 찍었다(위치·체력은 촬영용으로 맞춤). 커버는 게임 안 캐릭터·몬스터 그림으로 구성했다. 옛 한국어 그림(`cover_630x500.png`, `screen_*.png`)은 쓰지 않는다.
