# 003. iPad 지원

- 상태: 구현 중 (2026-12-12 홍 설계 확정 「확인했어. 그래, 고칠 거 다 고쳐줘」)
- 목표 버전: 1.3.0. 1.2.4 다음 릴리스다(2026-12-12 홍 「맞아. 그렇게 해야 돼」).
- 릴리스 주: 미정

## 문제

iPad에서 탭탭은 iPhone 앱으로 깔려 작은 창이나 확대 화면으로 돈다. iPad로 받는 사람이 적지 않다.

1. **스토어 빌드가 iPhone 전용이다.** 1.2.3 (3) IPA의 앱, Safari 확장, 공유 확장이 모두 `UIDeviceFamily = [1]`이고 방향은 세로만 있다. 타깃이 destinations를 지정하지 않아 `Tuist/ProjectDescriptionHelpers/Target+Templates.swift:45`의 기본값 `[.iPhone]`을 쓴다.
2. **받는 사람의 3분의 1이 iPad다.** 2026-10-28부터 12-01까지 첫 다운로드 14건 가운데 iPad가 5건이다(App Store Connect r3, 2026-12-04 조회).
3. **리뷰에서 두 번 요청했다.** 2026-08-03 「iPad로 사용하고 있는데 화면이 너무 작다」, 2025-12-13 「아이패드 최적화 및 위젯기능이 있으면 좋겠어요」(보관 레포 이슈 146).
4. **예전 시도는 그대로 합칠 수 없다.** `feat/ipad-mac-layout`(330e56d2, 2026-09-01)은 맥 앱의 사이드바 셸을 `Shell` 모듈로 옮겨 iPad에서 띄운다. 2026-12-11 기준으로 다음 문제가 있다.
   - develop과 텍스트 충돌이 4곳 난다.
   - develop이 뒤에 맥 전용으로 막은 `macHoverBackground`, `macFullScreenTopPadding`, `MacSearchBarButton`을 iOS에 연 코드가 부른다. grep으로 본 것이고 빌드는 하지 않았다.
   - iPad가 `AppView`를 건너뛰어 스플래시와 온보딩(확장 켜기 안내)이 나오지 않는다.
   - `Shell`과 `MacFeature`에 계측 호출이 없다.
   - 카테고리 ⋮ 메뉴(`SidebarCategoryRow.swift:41`), 카드 편집 버튼(`MacArticleCard+Subviews.swift:48`), 최근 검색 삭제(`SearchRecentRowView.swift:66`)가 마우스를 올려야만 보여서 손가락으로는 쓸 수 없다.
   - 최소 폭이 640pt(`RootView.swift:93`)라 좁은 Split View에서 잘릴 수 있다(추정).

## 바꿀 것

- 탭탭이 iPad에서 iPad 앱으로 깔리고 **맥 앱과 같은 수준의 화면**을 쓴다(2026-12-12 홍 「맥OS만큼의 UI가 되어야 돼」). 왼쪽 카테고리 사이드바, 위쪽 검색과 탭, 글 목록, 글 상세와 나란히 열리는 메모가 있다.
- 맥에서 마우스를 올려야만 보이던 버튼은 iPad에서 손가락으로 쓸 수 있게 한다.
- 새로 깔면 iPhone과 같은 온보딩이 나오고, 확장이 동작하기 전이면 첫 하이라이트 카드가 보인다.
- 네 방향을 모두 지원한다. Split View와 Slide Over에서 폭이 좁으면 iPhone 화면으로 바뀐다. iPhone은 지금처럼 세로만 지원한다.
- iPad Safari에서 더블탭 하이라이트와 메모가 되고, 공유 시트로 저장할 수 있다.
- App Store에 iPad 스크린샷이 올라간다.

## 하지 않을 것

- 위젯. 리뷰 요청은 있지만 별도 릴리스로 둔다.
- 하드웨어 키보드 단축키를 새로 만들기.
- macOS 앱의 모양과 동작 바꾸기. 화면 코드를 함께 쓰려고 파일을 옮기지만 맥 앱은 지금과 같아야 한다.

## 완료 조건

- [ ] iPad Pro 11, 13 시뮬레이터에서 새 설치 후 온보딩을 마치고 홈에 첫 하이라이트 카드가 보인다. 세로와 가로 모두 확인한다.
- [ ] 목록, 상세와 메모, 검색, 설정, 카테고리 추가와 수정, 링크 추가, 옮기기, 삭제가 13형과 11형의 세로, 가로, Split View, Slide Over, 다크 모드에서 잘리거나 겹치지 않는다. (화면별 시뮬레이터 스크린샷을 홍에게 보여 준다)
- [ ] 마우스 없이 손가락만으로 위 기능을 모두 쓸 수 있다. (시뮬레이터)
- [ ] 맥 앱의 화면과 동작이 1.1.0과 같다. (화면 비교)
- [ ] iPad에서 바텀시트와 시트가 화면 밖으로 밀리지 않는다. `UIScreen.main.bounds`를 쓰는 곳(`OnboardingHighlightGuideView.swift:159`, `ActionBottomSheet.swift:13,46`, `CategorySettingView.swift:20,57`)을 확인한다. (시뮬레이터)
- [ ] iPhone 17 시뮬레이터에서 화면과 방향이 지금과 같다.
- [ ] iPad 시뮬레이터 Safari에서 연습용 글을 더블탭해 하이라이트가 만들어지고 앱 홈에 보인다.
- [ ] iPad 시뮬레이터에서 공유 시트로 링크를 저장할 수 있다.
- [ ] 로그의 사용자 속성 `device_shell`이 iPad에서 `pad`다. (`log stream`)
- [ ] `TapTap`과 `TapTapMac` 빌드가 통과한다.
- [ ] `fastlane/screenshots/ko/`에 iPad 13형 해상도 스크린샷이 있다.

## 설계

2026-12-12 홍 확정.

### 화면을 어떻게 iPad에 맞출지

- 제안: `feat/ipad-mac-layout`(330e56d2)처럼 맥 앱의 셸을 `Shell` 모듈로 옮겨 맥과 iPad가 함께 쓴다. 2026-12-12에 develop 위에 얹어 시험했다(로컬 `spike/ipad-맥-셸`, `648fe4b4`). 충돌 4곳은 모두 양쪽을 넣으면 풀렸고, 맥 전용으로 막힌 공용 화면 6개를 열고 `macFullScreenTopPadding`에 iOS용 빈 구현을 넣자 빌드됐다. iPad Pro 13 가로와 세로, 11 세로, 다크 모드에서 목록, 상세, 메모, 검색, 설정, 카테고리 추가, 링크 추가가 맥 앱과 같은 모양으로 떴다. 화면: 아티팩트 「탭탭 iPad 화면」(비공개)
- 버린 대안: 2026-12-12 오전에 확정했던 「iPhone 화면을 유니버설로 쓰고 본문 폭 제한」. 빠르지만 넓은 화면을 쓰지 못한다. 홍이 맥 앱 수준을 요구했고, 시험해 보니 버린 이유였던 빌드와 충돌 비용이 예상보다 작았다.

### iPad에서 새로 할 것

| 지금 상태 | 할 일 |
|---|---|
| 카테고리 ⋮(`SidebarCategoryRow.swift:41`), 카드 편집(`MacArticleCard+Subviews.swift`), 최근 검색 삭제(`SearchRecentRowView.swift`), 하이라이트와 메모 편집(`HighlightItemView.swift:136`, `HighlightCommentView.swift:115`)이 호버로만 보임 | iPad에서는 늘 보이게 한다. 포인터를 쓰면 호버 효과도 그대로 동작한다 |
| iPad가 `AppView`를 건너뛰어 온보딩이 없음 | 온보딩은 iPhone 화면을 가운데 폭으로 쓰고, 끝나면 셸로 넘어간다 |
| 첫 하이라이트 카드, 클립보드 링크 배너가 없음 | 목록 위에 iPhone과 같은 조건으로 보인다 |
| Safari에서 돌아왔을 때 셸이 새 글을 바로 보이는지 확인하지 않음 | 확인하고, 안 보이면 활성화 때 다시 읽는다 |
| 설정의 앱 버전이 「1.1.0」으로 적혀 있음(`SettingAlertView.swift:43`) | 번들 버전을 읽는다. 확장 설정 방법과 하이라이트 방법 항목을 넣는다 |
| 셸과 `MacFeature`에 계측 호출이 0개 | iPhone과 같은 이벤트 이름으로 화면 진입, 링크 저장과 열기, 카테고리, 메모를 보낸다. 구분은 `device_shell=pad` |
| 맥 카드에 X, 인스타그램, 탭탭 로고가 없음 | `LinkBrand`를 함께 쓴다 |
| 최소 폭 640pt(`RootView.swift:93`) | 가로 크기가 compact이거나 폭이 640pt보다 좁으면 iPhone 화면을 보인다 |

### 타깃과 설정

- `Target+Templates.swift`의 destinations 기본값을 `[.iPhone, .iPad]`로 바꾼다. 앱, Safari 확장, 공유 확장, Feature, Shared, AnalyticsKit이 함께 바뀐다. `Core`, `DesignSystem`은 `[.iPhone, .iPad, .mac]`으로 바꾼다.
- iPad 방향은 `UISupportedInterfaceOrientations~ipad`에 네 방향을 넣는다. iPhone 키는 세로 그대로 둔다. 멀티태스킹을 지원하는 iPad 앱이 네 방향을 다 넣지 않으면 업로드 검증(ITMS-90474)에서 막힌다고 알려져 있는데, 지금 기준은 구현 첫 단계에서 Apple 문서로 다시 확인한다.
- 화면 크기는 `UIScreen.main.bounds` 대신 뷰가 받은 크기(`GeometryReader`나 `containerRelativeFrame`)로 읽는다. 창 크기와 화면 크기가 다른 Split View에서 틀어지기 때문이다.
- PIP 컨트롤러가 `connectedScenes.first`로 창을 고르는 곳(`simplePIPController.swift`)은 여러 창에서 다른 창을 잡을 수 있어 같이 고친다(추정, 시뮬레이터에서 확인).

### 스토어

- iPad 13형 스크린샷(2064×2752)을 `fastlane/screenshots/ko/`에 더한다. deliver가 해상도로 기기를 나누므로 레인은 바꾸지 않는다.
- iPad 지원으로 한 번 출시하면 다음 버전에서 iPad를 뺄 수 없다고 알려져 있다. 출시 전에 Apple 문서로 다시 확인한다.

## 작업

브랜치 `feat/ipad-맥-수준-화면`, PR #2로 2026-12-12에 develop 병합(`ff0245fd`).

1. `Shell` 모듈로 옮기기와 iPad 대상 설정. 완료.
2. iPad 화면 전환과 온보딩 연결. 완료. `PadHomeView`가 폭 640pt를 기준으로 셸과 iPhone 화면을 바꾸고, 첫 하이라이트 카드와 클립보드 배너는 `HomeFeature`를 그대로 쓴다.
3. 손가락으로 쓰기. 완료. `PointerStyle.needsVisibleControls`로 나눈다.
4. 설정, 로고, 계측. 완료. 셸은 `ShellEvents`로 알리기만 하고 iPad 앱이 분석 이벤트로 바꾼다.
5. 화면 확인. 시뮬레이터에서 자동 화면 검사 13개를 13형 밝은 화면과 11형 다크 모드로 돌렸다. 이 과정에서 고친 것: 11형 가로에서 키보드에 가리던 확인 버튼, 다크 모드에서 안 보이던 아이콘, 설정 배경과 겹친 제목줄, 안 닫히던 하이라이트 메뉴, 창 조절 버튼에 가리던 로고, 공유 저장 창의 빈 영역.
6. iPad Safari와 공유 확장. 완료. 트랙패드 두 번 클릭을 지원하게 했다. 돌아온 홈에 새 글이 바로 보인다.
7. 확장 아이콘 경로 오류. 완료. 1.2.4까지 설정 앱의 확장 화면에 빨간 오류 두 줄이 보인다.
8. 배포 전 검토에서 나온 것 고치기. 완료.
   - 넓은 화면과 좁은 화면이 저장소를 따로 들고 있어, 한쪽에서 지운 글, 하이라이트, 카테고리를 다른 쪽이 그리다 꺼졌다. iPad는 `mainContext` 하나를 같이 쓰고, 폭이 바뀔 때 `AppCoordinator.layoutChanged`로 쓰던 내용을 저장한 뒤 경로와 홈을 비운다.
   - 글 상세가 옛 내용을 통째로 다시 써서 Safari에서 단 메모와 다른 기기에서 고친 메모를 덮었다. 쓰기 직전에 저장소를 다시 읽고(`LinkDetailPersistence.refresh`), 손대지 않은 메모는 쓰지 않는다. 탭을 바꿀 때 쓰던 메모를 저장한다.
   - 11형 세로에서 사이드바를 열면 오른쪽이 잘리던 것, 검색과 홈 진입 이벤트가 두 번 나가던 것을 고쳤다.
   - 두 손가락 확대와 빠른 스크롤이 두 번 탭으로 처리되던 것을 고쳤다. iPhone에도 적용된다.
9. iPad 13형 스크린샷 4장. 만들었고 홍 확인을 기다린다. 아티팩트 「탭탭 iPad 스토어 스크린샷」(비공개).
10. 남음: App Store 제출. 1.2.4가 심사 중이라 출시된 뒤에 낸다.

창 폭이 640pt를 넘나들면 홈에서 다시 시작한다. 열어 둔 탭과 링크 추가 화면에 적던 주소는 이어지지 않는다.

자동 화면 검사는 손가락 두 번 탭을 재현하지 못한다(XCUITest의 `doubleTap`은 웹 페이지에 `touchend`를 한 번만 보낸다). 실기기에서 확인한다. 맥 화면은 창 없이 그려서 develop과 픽셀로 비교했다. 다크 모드에서 카테고리 창의 닫기 아이콘이 밝아진 것 말고는 같다.

## 홍이 확인할 것

- 실제 iPad에서 TestFlight 빌드로 온보딩, 확장 켜기, 하이라이트, 공유 저장이 되는지.
- 스토어 iPad 스크린샷이 마음에 드는지.

## 출시 후 볼 수치

| 지표 | 기준선 | 판정 기준 제안 | 못 미치면 |
|---|---|---|---|
| `device_shell=pad` 신규 기기 중 온보딩 완료 비율 | iPhone 호환 모드 기준 없음. 출시 전 4주를 기준선으로 뽑는다 | iPhone과 같은 수준 | iPad 온보딩 화면을 다시 본다 |
| 첫 다운로드 중 iPad 비율 | 14건 중 5건, 36% | 유지 이상 | ASO 스크린샷에서 iPad를 다시 본다 |
| 1점, 2점 리뷰 중 iPad 화면 언급 | 2건 | 0건 | |

판정은 출시 4주 뒤에 한다.

## 미결

- 없음. 설계를 홍이 확인하면 구현을 시작한다.
