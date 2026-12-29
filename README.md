# Pal Craft Planner · 팰 제작 플래너

팰월드 Steam PC에서 아이템 한 종류와 수량을 고르면 원재료 합계, 중간 부품, 제작 순서와 남는 수량을 보여주는 한국어 UE4SS 모드입니다.

**0.1.1 · 싱글플레이 테스트용**

0.1.0에서 타이틀 화면의 F6 입력 후 `Viewport rejected panel`이 기록됐습니다. 0.1.1은 월드에서 플레이어가 캐릭터를 조작할 수 있을 때만 패널을 만들고, UserWidget 안에 구성한 화면을 AddToViewport로 표시합니다. 계산과 모의 UI 테스트를 통과했고 수정본의 실게임 표시는 아직 확인하지 않았습니다. 창작마당에는 아직 게시하지 않았습니다.

## 로컬 설치

1. 게임을 종료합니다. [창작마당 UE4SS](https://steamcommunity.com/sharedfiles/filedetails/?id=3625223587)를 구독하고 팰월드 모드 관리에서 모드 사용과 UE4SS를 활성화합니다. 이미 수동 설치한 UE4SS가 있다면 중복 로더를 설치하지 말고 해당 설치 방식의 Mods 경로를 사용하세요.
2. UE4SS 설치를 적용한 후 게임을 닫고, 이 저장소 또는 설치 ZIP의 **PalCraftPlanner 폴더 전체**를 아래 위치에 복사합니다. 폴더가 두 번 중첩되지 않도록 확인하세요.

```text
Steam/steamapps/common/Palworld/Mods/NativeMods/UE4SS/Mods/
└── PalCraftPlanner/
    ├── enabled.txt
    ├── Info.json
    ├── thumbnail.png
    └── Scripts/
        ├── main.lua
        └── pcp_*.lua
```

3. 싱글플레이 월드에 들어가 F6을 누릅니다. 이 방식은 UE4SS가 enabled.txt로 로드하므로 게임의 창작마당 구독 목록에 별도 항목이 생기지 않습니다.
4. 제거하려면 게임을 닫고 복사한 PalCraftPlanner 폴더만 삭제합니다. 나중에 창작마당 버전으로 전환할 때도 수동 설치본을 먼저 제거합니다.

패널이 열리지 않으면 `Palworld/Mods/NativeMods/UE4SS/UE4SS.log`에서 `[PalCraftPlanner]`를 검색합니다. `0.1.1 loaded`가 없으면 UE4SS 활성화와 폴더 경로를 확인합니다. `F6 ignored`는 아직 플레이어가 준비되지 않은 상태이고 `Panel opened`는 패널이 화면에 등록된 상태입니다. 패널 생성 오류가 발생하면 계산 결과와 오류가 로그에 출력됩니다.

## 조작

| 키 | 동작 |
|---|---|
| F6 | 패널 열기 / 닫기 |
| F5 | 무기 → 탄약 → 스피어 → 소재 |
| F7 / F8 | 이전 / 다음 아이템 |
| 숫자열 오른쪽 - / = | 목표 수량 1 감소 / 증가 |
| Page Up / Page Down | 10 증가 / 감소 |
| F9 | 요약 / 제작 트리 전환 |

수량은 1~9,999개이며 아이템을 바꿔도 유지됩니다. 패널은 게임을 일시 정지하거나 다른 입력을 차단하지 않습니다. 단축키 변경은 [main.lua](PalCraftPlanner/Scripts/main.lua)의 bind 호출에서 할 수 있습니다.

## 지원 범위

| 분류 | 기본 제작법 24종 |
|---|---|
| 무기 | 쇠뇌, 머스킷, 핸드건, 돌격 소총 |
| 탄약 | 조악한 탄약, 핸드건 탄약, 돌격 소총 탄약 |
| 스피어 | 팰, 메가, 기가, 테라, 울트라, 전설 |
| 소재 | 금속 주괴, 제련 주괴, 팰 금속 주괴, 못, 나무 판자, 숯, 화약, 시멘트, 폴리머, 카본 섬유, 전자기판 |

* 요약에는 채집할 재료와 제작 순서가 나옵니다. 제작량은 모든 상위 부품에서 필요한 수량을 더한 뒤 묶음 단위로 올림합니다.
* 트리에는 각 경로의 직접 소모량이 나옵니다. 공통 부품은 첫 등장 위치에서 전체 필요량 기준으로 한 번만 펼칩니다. 원재료 합계는 요약에서 확인하세요.
* 보유량은 0으로 가정합니다. 섬유와 팰지움 파편은 직접 수집하고 카본 섬유는 석탄을 쓰는 경로입니다. 등급별 설계도, 재고 차감, 자동 제작, 목표 저장은 지원하지 않습니다.

### 데이터 출처와 한계

[카탈로그](PalCraftPlanner/Scripts/pcp_catalog.lua)는 아이템 ID별 한글 이름과 1회 생산량(output), 재료별 수량(materials)을 담습니다. 내장값은 PalDB 한국어판의 기본 제작법을 참고했습니다. 예를 들어 [쇠뇌](https://paldb.cc/ko/Crossbow), [못](https://paldb.cc/ko/Nail), [금속 주괴](https://paldb.cc/ko/Ingot), [나무 판자](https://paldb.cc/ko/Wooden_Board), [핸드건 탄약](https://paldb.cc/ko/Handgun_Ammo), [전설 스피어](https://paldb.cc/ko/Legendary_Sphere), [카본 섬유](https://paldb.cc/ko/Carbon_Fiber)의 제작법을 사용합니다.

패널을 열 때 [게임 연동 코드](PalCraftPlanner/Scripts/pcp_live.lua)가 메모리에 로드된 DT_ItemRecipeDataTable 및 _Common에서 UE4SS FindRow를 시도합니다. 결과물 ID와 재료 종류가 내장값과 모두 일치하는 행만 생산량과 소모량을 갱신합니다. 지원되지 않는 UE4SS, 다른 행 이름이나 재료 구성은 내장값을 사용합니다. 화면 상단에 현재 목표의 출처가 표시됩니다. 게임 버전과 다른 모드에 따라 내장값이 실제 제작대와 다를 수 있습니다.

## 검증과 다음 작업

저장소 최상위에서 Lua 5.4로 각각 실행합니다.

```sh
lua tests/plan.lua
lua tests/ui.lua
```

- [x] 24종 × 4개 수량, 묶음 올림, 여러 경로의 공통 재료 합산, 잘못된 입력과 순환 참조 검사
- [x] 모의 UE4SS에서 키 입력, 패널 전환, 게임 값과 내장값 혼합, 잘못된 행 무시 검사
- [x] 모의 UE4SS에서 타이틀·월드 로딩 중 생성 차단, 패널 등록 실패 후 재시도, 월드 전환 후 다시 열기 검사
- [ ] 실게임에서 F6 → = 두 번으로 쇠뇌 3개 확인. 내장값 기준 금속 광석 64, 목재 150, 돌 120, 금속 주괴 32, 못 6개 필요 / 10개 생산 / 4개 남음
- [ ] F9로 공통 부품 표시 확인 후 F6으로 닫고 월드 재입장 및 한글 표시 확인
- [ ] 실제 작업대와 대조 후 차이가 나는 항목의 출처, 게임 버전, 1회 생산량과 재료 수량 기록

## 창작마당 패키지

[공식 패키지 문서](https://github.com/pocketpairjp/PalworldModUploader/blob/main/PalworldModUploader/docs/en/02-Package.md)에 맞춰 PalCraftPlanner 안에 Info.json, thumbnail.png, Scripts를 배치했습니다. 공식 업로더가 생성한 항목 폴더의 바로 아래에 이 세 항목을 배치하고 UE4SSExperimentalPW 의존성을 확인합니다. enabled.txt는 수동 테스트용입니다. 서버 설치 규칙은 포함하지 않습니다.
