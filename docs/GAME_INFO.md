# 게임 기본 정보

스토어 페이지, 내보내기 설정, 보도 자료에 쓰는 기본 정보를 한 곳에 모은다. 값을 바꾸면 아래 "어디에 반영되나" 표의 위치도 같이 고친다.
기획 결정은 `docs/GDD.md`가 우선이다.

## 기본

| 항목 | 값 |
| --- | --- |
| 이름 | Strikeweave (가제, 바뀔 수 있음. 코드·경로에는 넣지 않는다) |
| 이름 뜻 | 타격(Strike)을 엮다(Weave): 스킬 순서와 속성을 엮어 대미지를 만든다 |
| 장르 | 2D 탑다운 액션 로그라이트 (웨이브 아레나) |
| 한 줄 소개 (한) | 스킬과 속성의 순서를 이어 콤보를 터뜨리며 끝없는 던전을 내려가는 액션 로그라이트 |
| 한 줄 소개 (영) | An action roguelike about chaining skills and elements in the right order to delve ever deeper |
| 짧은 문구 (영) | Order is damage. |
| 한 판 길이 | 10~20분 |
| 플레이 인원 | 1인, 오프라인 (온라인·서버 기능 없음) |
| 플랫폼 | PC (Windows). 웹 데모(itch.io)는 선택 |
| 조작 | 마우스 + 키보드 (좌클릭 이동, 우클릭 회피, Space 평타, Q/W/E/R/F 스킬). 게임패드 지원. 키 설정 가능 |
| 언어 | 한국어, 영어 |
| 화면 | 가로 640x360 기준, 정수 배율 확대. 그림은 Godot 안에서 도형(Polygon2D·셰이더)으로 만든 단순한 스타일(픽셀 아트 아님) |
| 엔진 | Godot 4.7 (Compatibility 렌더러) |
| 버전 | 0.1.0 (데모 전) |
| 개발 | 1인 개발 |
| 판매 방식 | 체험판(데모) 무료, 정식판은 한 번 사는 유료 게임. 광고·인게임 결제 없음 (GDD 2026-12-21 결정) |
| 공개 순서 | itch.io 무료 데모 → 반응 확인 → Steam 유료 출시 검토 |
| 연령 | 판타지 폭력(사실적인 피 연출 없음, 적은 파티클로 사라짐). 등급 신청 때 이 기준으로 답한다 |

## 소개 글

### 짧은 소개 (스토어 요약, 한)
스킬 다섯 칸, 순서가 곧 대미지. 베기 다음 찌르기, 얼음 다음 불처럼 어떤 순서로 잇느냐에 따라 같은 스킬도 몇 배 세진다. 웨이브를 넘고 보스를 쓰러뜨리며 무기와 스킬, 룬과 장신구를 키워 더 깊이 내려가자.

### 짧은 소개 (영)
Five skill slots. Order is damage. Slash into Thrust, Ice into Fire: the order you chain your skills can multiply the same hit several times over. Survive the waves, break the bosses, and grow your weapons, skills, runes and trinkets to delve ever deeper.

### 특징
- **순서 콤보**: 같은 적에게 스킬을 이어 맞히면 앞 스킬과 뒤 스킬의 태그 순서로 배율이 오르거나 내린다.
- **속성 반응과 상성**: 불·물·번개·바람·땅·독. 상태가 걸린 적에게 다른 속성을 맞히면 반응이 터진다.
- **360도 조준**: 마우스(또는 오른쪽 스틱)로 어느 방향이든 친다. 근접·원거리 스킬을 한 무기에 섞어 쓴다.
- **두 가지 모드**: 끝없이 내려가는 단계 모드, 보스를 연달아 잡는 보스 러시(각성 20단계).
- **판 밖 성장**: 판 안 레벨업 없이, 무기 강화·스킬 강화와 조합·룬·장신구로 영구 성장.

## 아이콘·그림

| 파일 | 용도 |
| --- | --- |
| `icon.svg` | 프로젝트·창 아이콘 (직접 그린 도형: 칼날을 감는 불·물 두 실) |
| `assets/icon/icon_256.png` | Windows 실행 파일 아이콘 (내보낼 때 ICO로 바뀜), 스토어 썸네일 원본 |

아이콘을 고치면 `icon.svg`를 고친 뒤 PNG를 다시 만든다(Godot `Image.load_svg_from_string` → `save_png`).
스토어용 큰 그림(itch.io 커버 630x500, Steam 캡슐 등)은 아직 없다. 공개 전에 만든다.

## 어디에 반영되나

| 정보 | 위치 |
| --- | --- |
| 이름·설명·버전·아이콘·시작 화면 색 | `project.godot` `[application]` (`config/name`, `config/description`, `config/version`, `config/icon`, `boot_splash/bg_color`) |
| 실행 파일 이름·버전·아이콘·설명 | `export_presets.cfg` Windows (`application/product_name`, `file_version`, `product_version`, `icon`, `file_description`) |
| 화면에 보이는 한 줄 소개 | `translations/strings.csv` `MENU_TAGLINE` |
| 에셋 출처 | `assets/CREDITS.md` |

## 공개 전에 사람이 정할 것

- 개발자 표기 이름: bigStar (2026-12-22 결정, `application/company_name`, `copyright`에 넣음).
- 최종 이름과 상표 검색.
- 스토어 큰 그림, 스크린샷, 짧은 영상.
- 정식판 가격.

## 내보내기와 배포 (개발자용)

- Godot 에디터 → 편집기 → 내보내기 템플릿 관리에서 4.7.2 템플릿을 설치한 뒤 `export_presets.cfg`의 "Windows Desktop"·"Web"으로 내보낸다. 결과는 `builds/`(git 제외). 명령: `godot --headless --export-release "Windows Desktop" builds/windows/strikeweave.exe`, `godot --headless --export-release "Web" builds/web/index.html`.
- 테스트·GUT·docs·.claude는 빌드에서 빠진다(`exclude_filter`). PCK 암호화는 엔진을 직접 빌드해야 해서 쓰지 않는다. 세이브는 따로 암호화된다.
- Web은 Compatibility 렌더러·단일 스레드라 itch.io의 SharedArrayBuffer 옵션은 끈다. 파티클·셰이더·소리, 브라우저 세이브 유지를 직접 확인한다.
- **배포 zip에는 `assets/CREDITS.txt`를 같이 넣는다**(나눔고딕 SIL OFL 1.1은 폰트를 배포할 때 라이선스 전문을 함께 줘야 한다). Windows: `strikeweave.exe` + `CREDITS.txt`. Web: `builds/web` 안의 파일 + `CREDITS.txt`.
