# itch.io 페이지 입력값

itch.io "Edit game" 화면에 위에서부터 그대로 옮겨 넣는다. 소개글 원본은 `docs/store.md`. 그림은 `builds/dist/itch/`(git 제외, 다시 만들 때는 게임 화면을 찍어서 만든다).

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

**Chain your skills.** Hit the same enemy with skills in quick succession and the tags of the previous and next skill decide the multiplier. Slash into pierce hits hard, the reverse is weak, and ice into fire doubles your damage. How you order your five cooldown-based skill slots is the heart of the game.

**Element matchups multiply on top.** A skill's element comes from the rune slotted into it. Enemies can carry elements too: match well and you deal more, match badly and you deal less. Runes also add status effects such as burn, poison and shock. Order and matchup multiply together, so picking runes and filling slots is part of your build.

**Elements chain.** Burn then wind ignites, frozen then earth shatters, shocked then water conducts. Every status-and-element pair has its own reaction, and fused runes count as both of their elements.

**A different battlefield per zone.** Fire, water, lightning, poison, earth and wind zones reshape the fight with terrain: fire burns, poison stacks, wind pushes you around. Monsters and bosses in a zone take on its element.

**Growth happens between runs.** There is no in-run leveling. Runes, skill shards, accessories and currency go into permanent weapon and skill upgrades, fusing two unlocked skills into a new one, rune fusion and slot setup. Raise two weapons far enough and you can fuse them into a new weapon.

**Two ways to play.** In Stage mode each weapon clears stages one by one against stronger enemies and bosses. In Boss Rush you take down six bosses back to back, and every win opens a new Awakening level with fiercer bosses and new rules.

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

### Windows download

Windows may show "Windows protected your PC" because the game is not code-signed. Click **More info → Run anyway**. Saves are stored in `%APPDATA%\strike-weave`.

The browser version saves in your browser's storage. Clearing site data resets your progress.

---

## 한국어

**순서가 곧 대미지.** Strikeweave는 직접 조작하는 탑다운 액션 로그라이트입니다. 자동 공격은 없습니다. 마우스(또는 패드)로 움직이고 조준하며, 스킬 다섯 개를 내가 정한 순서로 씁니다.

> 🎮 **무료 체험판** · 한국어 / 영어 · 마우스+키보드 또는 패드 · 한 판 10~20분

**순서가 대미지를 만든다.** 같은 적에게 짧은 시간 안에 스킬을 이어 맞히면, 앞 스킬과 뒤 스킬의 태그 조합에 따라 대미지가 크게 늘거나 줄어든다. 베기 다음에 찌르기는 강하고, 반대로 하면 약하다. 얼음 다음에 불은 두 배다. 쿨타임이 있는 스킬 다섯 칸을 어떤 순서로 쓸지가 이 게임의 핵심이다.

**속성 상성이 한 번 더 곱해진다.** 스킬의 속성은 룬에서 온다. 적도 속성을 가질 수 있고, 맞는 속성으로 치면 대미지가 오르고 틀리면 줄어든다. 속성 룬은 화상, 독, 감전 같은 상태 효과도 건다. 순서 배율과 상성 배율이 곱해지니, 룬을 고르고 칸을 채우는 것까지가 빌드다.

**속성이 이어진다.** 화상 걸린 적을 바람으로 치면 발화, 빙결된 적을 땅으로 치면 파쇄, 감전된 적을 물로 치면 전도. 상태와 속성의 짝마다 반응이 있어서 스킬과 룬을 어떻게 이어 쓸지가 곧 빌드다. 합성 룬은 재료 속성 둘 모두로 반응한다.

**지역마다 다른 전장.** 불, 물, 번개, 독, 땅, 바람 지역이 있고 지형이 전투에 영향을 준다. 불 지형은 태우고, 독 지형은 겹겹이 쌓이고, 바람 지형은 밀어낸다. 지역의 몬스터와 보스는 그 속성을 띤다.

**성장은 판 밖에서.** 판 안에서 레벨업은 없다. 얻은 룬, 스킬 조각, 장신구, 재화로 무기와 스킬을 강화하고, 해금한 스킬 둘을 조합하고, 룬을 합성하고, 스킬 칸을 짠다. 무기 둘을 충분히 키우면 둘을 합친 합성 무기가 열린다.

**두 가지 도전.** 단계 모드에서는 무기마다 단계를 하나씩 깨며 점점 강한 적과 보스에 도전한다. 보스 러시에서는 보스 여섯을 연달아 쓰러뜨리고, 이길 때마다 열리는 각성 단계에서 더 사나워진 보스와 새 규칙에 맞선다.

**모으는 재미.** 보스만 떨구는 전리품 장신구와 스킬 조각, 속성이 정해진 고유 스킬, 업적을 달성해야만 얻는 망토와 무기 모양이 있다. 외형은 겉모습만 바꾸고 능력치에는 영향을 주지 않는다.

### 조작

좌클릭 이동 · 우클릭 회피 · Space 평타(누르고 있으면 연속) · Q W E R F 스킬 · Esc 일시정지. 패드도 지원하며, 키와 버튼은 설정에서 바꿀 수 있습니다. 색약 모드가 있습니다.

### Windows 다운로드

서명되지 않은 실행 파일이라 "Windows의 PC 보호" 창이 뜰 수 있습니다. **추가 정보 → 실행**을 누르세요. 세이브는 `%APPDATA%\strike-weave`에 저장됩니다. 웹 버전은 브라우저 저장소에 저장되어, 사이트 데이터를 지우면 진행이 초기화됩니다.

---

Made solo by bigStar with Godot 4, with the help of generative AI for code, text and in-engine graphics. Sound effects: Kenney (CC0). Font: Nanum Gothic (SIL OFL 1.1). Full credits are in `CREDITS.txt` inside each download.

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
| AI generation disclosure | **Yes** (생성형 AI를 써서 만들었다고 표시, 2026-12-22 결정). 항목: Code, Text and dialogue, Graphics(그림을 그리는 코드도 AI로 작성). Sound는 체크하지 않음(Kenney CC0 효과음) |

## 그림 (`builds/dist/itch/`)

| 파일 | 칸 |
| --- | --- |
| `cover_630x500.png` | Cover image |
| `screen_battle.png`, `screen_menu.png`, `screen_skills.png`, `screen_looks.png`, `screen_guide.png` | Screenshots (전투 장면은 실제로 플레이하며 콤보·보스가 보이는 화면을 2~3장 더 찍어 바꾸면 좋다) |
