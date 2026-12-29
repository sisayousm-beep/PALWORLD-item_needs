# Pal Craft Planner · 팰 제작 플래너

팰월드 Steam PC용 UE4SS 모드입니다. 여러 아이템과 건축물을 한 목록에 담고, 가방과 현재 거점에서 쓸 수 있는 재료를 반영해 채집량과 제작 순서를 계산합니다.

**0.2.0 · 싱글플레이 테스트용**
0.1.1의 기본 창은 실게임에서 열리는 것을 확인했습니다. 0.2.0의 인터랙션과 재고 연동은 모의 테스트를 통과했고 게임에서 확인이 필요합니다. Steam 창작마당에 아직 게시하지 않았습니다.

## 빠른 시작

1. [창작마당 UE4SS](https://steamcommunity.com/sharedfiles/filedetails/?id=3625223587)를 구독하고 팰월드 모드 관리에서 모드 사용과 UE4SS를 활성화합니다. 이미 수동 설치한 로더가 있다면 중복 설치를 피하세요.
2. 게임을 닫고 ZIP 안의 PalCraftPlanner 폴더를 아래 위치에 복사합니다. 수동 설치한 UE4SS는 해당 로더의 Mods 폴더를 사용합니다. 업데이트할 때는 기존 폴더 안에 파일을 덮어쓰고 planner-*.txt 파일은 유지합니다.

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

3. 싱글플레이 월드에 들어가 캐릭터가 나타나면 **F6**을 누르세요. 타이틀과 로딩 중에는 동작하지 않습니다.
4. 왼쪽에서 아이템을 검색하고 수량을 정한 뒤 **목표 등록**을 누르세요. 다른 항목도 같은 방법으로 추가합니다. 같은 항목을 다시 등록하면 해당 목표 수량이 바뀝니다. 오른쪽 위 **선택 미리보기 / 목표 합산**으로 계산 대상을 바꿉니다.
5. **HUD 고정**을 누르면 현재 계산 결과의 부족분만 화면 오른쪽에 남습니다. F6으로 돌아오거나 Home으로 숨깁니다. HUD 고정 상태와 수동 보유량은 재시작 시 초기화됩니다.

### 화면과 조작

| 탭 | 확인하거나 바꾸는 내용 |
|---|---|
| 필요 재료 | 수집처, 필요량, 보유량, 부족량. 아래에서 부족분만 필터링 |
| 제작 순서 | 먼저 만들 부품, 추천 시설, 제작 횟수, 생산량, 남는 수량 |
| 제작 트리 | 각 경로의 소모량과 전체 합계. 공통 재료는 한 번만 전개 |
| 내 목표 | 등록된 목표 수량 및 확보량. 수정 후 왼쪽의 목표 수정으로 확정하거나 제거 |
| 수급 경로 | 중간 부품을 직접 수집하거나 제작. 대체 제작법이 있으면 차례로 전환 |
| 보유량 | 완제품·중간 부품·원재료별 수량. 직접 입력 모드에서 하단에 숫자를 적고 해당 행의 입력 버튼 선택 |

| 기본 키 | 기능 |
|---|---|
| F6 | 열기 / 닫기. HUD에서 전체 창 복귀 |
| F5 · F7 · F8 | 분류 전환 · 이전 · 다음 |
| 숫자열 - / = · Page Up / Down | 1 감소 / 증가 · 10 증가 / 감소 |
| Insert · F9 | 등록 또는 수정 · 다음 탭 |
| Home | 열린 패널을 HUD로 전환 / 고정 해제 |
| End | 제작대에서 선택한 제작법을 미리보기로 가져오기. 수량을 확인한 뒤 등록 |

단축키는 [pcp_keys.lua](PalCraftPlanner/Scripts/pcp_keys.lua)의 첫 번째 값을 수정하고 재시작합니다. 화면의 단축키 안내는 기본값입니다. [pcp_language.lua](PalCraftPlanner/Scripts/pcp_language.lua)에서 ko 또는 en을 선택합니다. 동적으로 추가된 이름은 게임 언어를 사용합니다. The default language is Korean. Change the language to `en` and restart. Press F6 in a world, select a target, choose a quantity, add the goal and press Home to track it.

### 재고와 계산 기준

* 오른쪽 위 재고 버튼을 누를 때마다 가방 + 현재 거점, 가방만, 총 필요량, 직접 입력 순으로 바뀝니다. 현재 거점 합계는 게임의 사용 가능 수량 기준입니다. 멀리 있는 다른 거점은 합치지 않습니다. 거점 밖으로 이동하면 표시량이 바뀔 수 있습니다.
* 조회에 실패하면 가방만 사용하거나 보유 칸에 — 를 표시하고 총량을 보여줍니다. 수동 입력은 별도 모드에서만 적용됩니다. 열린 패널과 HUD는 주기적으로 수량을 다시 읽습니다.
* 목표는 최종 확보 수량입니다. 이미 가진 완제품부터 차감한 뒤, 같은 중간 부품의 수요를 합산하고 재고를 한 번만 사용합니다. 남은 수량을 1회 생산량으로 나누고 올림합니다. 건축물은 새로 지을 개수로 취급합니다. 이미 지은 건물은 집계하지 않습니다.
* **최대**는 현재 선택한 한 종류만 추가로 생산할 수 있는 목표량입니다. 다른 목표에 재료를 예약하지 않고 기술 해금과 설비 보유 여부는 검사하지 않습니다. 목표는 1~9,999개입니다.
* 33종의 기본 제작법과 메모리에 올라온 아이템·건축물 제작 테이블에서 읽을 수 있는 추가 항목을 함께 사용합니다. 모든 게임 버전, 설계도, 다른 모드의 제작법을 보장하지 않습니다. 이름 조회가 안 되는 항목은 ID를 표시합니다. 원재료 획득처와 시설 안내는 알려진 항목을 중심으로 제공합니다. 작업대 선택은 게임의 현재 제작 설정 모델이 있을 때 가능합니다.
* 자동 제작, 실제 자원 소비, 세이브 편집, 서버 기능은 포함하지 않습니다. 게임이 일시정지되지는 않습니다.

### 목표 보관 및 진단

목표와 수급 경로는 모드 폴더에 월드 공통으로 자동 저장됩니다. `planner-0.txt`가 현재 목록이고 1~3번 파일은 프리셋입니다. 슬롯 번호를 눌러 전환하고 저장이나 불러오기를 두 번 눌러 확정합니다. 저장 실패 메시지가 뜨면 폴더 쓰기 권한을 확인하세요. 제거 전 보관할 목록 파일을 따로 복사하고 게임을 종료한 뒤 PalCraftPlanner 폴더만 제거합니다.

문제 발생 시 `Palworld/Mods/NativeMods/UE4SS/UE4SS.log`에서 `[PalCraftPlanner]`를 검색합니다. `0.2.0 loaded`는 로드 성공, `F6 ignored`는 월드 진입 대기, `item rows`는 읽은 제작법 수, `Panel opened`와 `HUD opened`는 화면 등록 성공을 뜻합니다. 0.1.0 타이틀에서 발생했던 화면 등록 오류를 피하기 위해 플레이어 생성 이후에만 UserWidget을 등록합니다.

## 개발 및 검증

[계산](PalCraftPlanner/Scripts/pcp_plan.lua)은 Lua 테이블로 된 목표 수량, 보유량, 경로 선택을 입력받아 단계별 필요량, 부족량, 제작 횟수, 잉여량을 반환합니다. [게임 연동](PalCraftPlanner/Scripts/pcp_live.lua)은 읽은 값을 Lua로 복사하고 [화면](PalCraftPlanner/Scripts/pcp_panel.lua)은 UMG로 구성합니다. 저장 파일은 코드로 실행하지 않습니다.

최상위 폴더에서 Lua 5.4로 실행합니다.

```sh
lua tests/plan.lua
lua tests/live.lua
lua tests/storage.lua
lua tests/ui.lua
```

- [x] 기본 33종 × 수량 4개, 건축물, 혼합 목표, 중간 재고, 묶음, 순환, 최대치
- [x] 모의 게임 테이블과 재고 조회 실패, 한글 검색, 영어 표시, 저장 복구, 입력과 HUD
- [ ] 실게임에서 총 필요량 모드로 쇠뇌 3개와 머스킷 1개 합산. 기본값은 광석 116, 목재 180, 돌 120, 섬유 15, 고급 팰 기름 5. 못 3개만 보유한 경우 광석 114
- [ ] 실제 거점 출입에 따른 재고 갱신, 입력 포커스 복원, 작업대 End, 재접속 및 멀티플레이 호환성 확인

[창작마당 패키지 규격](https://github.com/pocketpairjp/PalworldModUploader/blob/main/PalworldModUploader/docs/en/02-Package.md)에 따라 Info.json, thumbnail.png, Scripts를 사용합니다. enabled.txt는 로컬 설치용입니다. 제작법 참고 자료는 [PalDB](https://paldb.cc/ko/), 게임 연동 참고 자료는 [PalworldModdingKit](https://github.com/localcc/PalworldModdingKit/tree/main/Source/Pal/Public)과 [UE4SS](https://docs.ue4ss.com/release/lua-api/classes/udatatable.html)입니다.
