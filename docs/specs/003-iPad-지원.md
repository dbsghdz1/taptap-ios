# 003. iPad 지원

- 상태: 초안
- 목표 버전: 1.3.0
- 릴리스 주: 미정. 002 출시 뒤에 정한다.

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

- 탭탭이 iPad에서 iPad 앱으로 깔리고 화면 전체를 쓴다.
- iPad에서는 네 방향을 모두 지원하고, Split View와 Slide Over에서도 화면이 잘리지 않는다. iPhone은 지금처럼 세로만 지원한다.
- iPad에서도 온보딩, 첫 하이라이트 카드, 홈, 링크 목록, 상세, 검색, 설정이 iPhone과 같은 흐름으로 동작한다. 넓은 화면에서는 본문 폭을 제한해 가운데에 둔다.
- iPad Safari에서 더블탭 하이라이트와 메모가 되고, 공유 시트로 링크를 저장할 수 있다.
- App Store에 iPad 스크린샷이 올라간다.

## 하지 않을 것

- 사이드바, 목록, 상세를 나란히 두는 iPad 전용 배치. 아래 「설계」의 버린 대안이다. iPad 사용 수치를 본 뒤 다시 정한다.
- 하드웨어 키보드 단축키와 포인터 호버 효과.
- 위젯. 리뷰 요청은 있지만 별도 릴리스로 둔다.
- macOS 앱 수정. 동결 상태를 유지한다.

## 완료 조건

- [ ] iPad Pro 11, 13 시뮬레이터에서 새 설치 후 온보딩을 마치고 홈에 첫 하이라이트 카드가 보인다. 세로와 가로 모두 확인한다.
- [ ] iPad에서 홈, 링크 목록, 상세, 검색, 설정, 카테고리 설정이 세로, 가로, Split View 절반 폭에서 잘리거나 겹치지 않는다. (시뮬레이터 스크린샷)
- [ ] iPad에서 바텀시트와 시트가 화면 밖으로 밀리지 않는다. `UIScreen.main.bounds`를 쓰는 곳(`OnboardingHighlightGuideView.swift:159`, `ActionBottomSheet.swift:13,46`, `CategorySettingView.swift:20,57`)을 확인한다. (시뮬레이터)
- [ ] iPhone 17 시뮬레이터에서 화면과 방향이 지금과 같다.
- [ ] iPad 시뮬레이터 Safari에서 연습용 글을 더블탭해 하이라이트가 만들어지고 앱 홈에 보인다.
- [ ] iPad 시뮬레이터에서 공유 시트로 링크를 저장할 수 있다.
- [ ] 로그의 사용자 속성 `device_shell`이 iPad에서 `pad`다. (`log stream`)
- [ ] `TapTap`과 `TapTapMac` 빌드가 통과한다.
- [ ] `fastlane/screenshots/ko/`에 iPad 13형 해상도 스크린샷이 있다.

## 설계

홍 확정 전이다.

### 화면을 어떻게 iPad에 맞출지

- 제안: 지금의 iPhone 화면을 그대로 유니버설로 쓰고, 넓은 폭에서는 본문 최대 폭을 정해 가운데에 둔다. 온보딩, 첫 하이라이트 카드, 계측이 iPad에서도 바로 동작하고, 고칠 곳이 화면 크기를 직접 읽는 몇 군데로 좁혀진다. 한 주 릴리스 크기에 들어간다.
- 버린 대안: `feat/ipad-mac-layout`의 맥 셸을 iPad에 쓰기. 넓은 화면을 더 잘 쓰지만, 위 문제 4를 모두 풀어야 하고 온보딩과 계측을 셸에 새로 붙여야 해서 두세 릴리스가 든다. 유니버설 출시 뒤 `device_shell=pad` 사용자의 재방문을 보고 다시 정한다. 브랜치는 지우지 않고 둔다.

### 타깃과 설정

- `Target+Templates.swift`의 destinations 기본값을 `[.iPhone, .iPad]`로 바꾼다. 앱, Safari 확장, 공유 확장, Feature, Shared, AnalyticsKit이 함께 바뀐다. `Core`, `DesignSystem`은 `[.iPhone, .iPad, .mac]`으로 바꾼다.
- iPad 방향은 `UISupportedInterfaceOrientations~ipad`에 네 방향을 넣는다. iPhone 키는 세로 그대로 둔다. 멀티태스킹을 지원하는 iPad 앱이 네 방향을 다 넣지 않으면 업로드 검증(ITMS-90474)에서 막힌다고 알려져 있는데, 지금 기준은 구현 첫 단계에서 Apple 문서로 다시 확인한다.
- 화면 크기는 `UIScreen.main.bounds` 대신 뷰가 받은 크기(`GeometryReader`나 `containerRelativeFrame`)로 읽는다. 창 크기와 화면 크기가 다른 Split View에서 틀어지기 때문이다.
- PIP 컨트롤러가 `connectedScenes.first`로 창을 고르는 곳(`simplePIPController.swift`)은 여러 창에서 다른 창을 잡을 수 있어 같이 고친다(추정, 시뮬레이터에서 확인).

### 스토어

- iPad 13형 스크린샷(2064×2752)을 `fastlane/screenshots/ko/`에 더한다. deliver가 해상도로 기기를 나누므로 레인은 바꾸지 않는다.
- iPad 지원으로 한 번 출시하면 다음 버전에서 iPad를 뺄 수 없다고 알려져 있다. 출시 전에 Apple 문서로 다시 확인한다.

## 작업

1. Apple 문서로 iPad 방향 요건과 iPad 지원 철회 불가 규칙 확인.
2. destinations와 iPad 방향 설정, 빌드 통과.
3. 화면 크기를 직접 읽는 곳을 뷰 크기 기반으로 교체.
4. 넓은 폭에서 본문 최대 폭 적용(홈, 목록, 상세, 검색, 설정, 온보딩).
5. iPad 시뮬레이터에서 화면별 세로, 가로, Split View 확인과 수정.
6. iPad Safari 확장과 공유 확장 확인.
7. iPad 스크린샷과 스토어 문구.
8. 버전 1.3.0과 릴리스 노트.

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

- 화면 맞춤 방식. 위 제안(유니버설과 폭 제한)과 맥 셸 가운데 홍이 정한다.
- 릴리스 순서. 2026-12-04에는 002 다음을 ASO로 정했다. iPad를 ASO보다 먼저 하면 ASO에서 iPad 스크린샷까지 한 번에 다듬을 수 있다. 홍이 정한다.
