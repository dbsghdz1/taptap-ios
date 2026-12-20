import ProjectDescription
import ProjectDescriptionHelpers

enum Scheme: String {
  case DEV
  case RELEASE
}

let appTarget = Target.target(
  name: Project.appName,
  product: .app,
  infoPlist: .extendingDefault(
    with: [
      "UILaunchScreen": [
        "UIColorName": "",
        "UIImageName": "",
      ],
      "CFBundleDevelopmentRegion": "en",
      "CFBundleLocalizations": ["en", "ko", "ja", "es", "zh-Hans", "zh-Hant"],
      "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
      "CFBundleDisplayName": "$(INFOPLIST_KEY_CFBundleDisplayName)",
      "CFBundleShortVersionString": "$(MARKETING_VERSION)",
      "ITSAppUsesNonExemptEncryption": false,

      "AMPLITUDE_API_KEY": "$(AMPLITUDE_API_KEY)",
      "MIXPANEL_TOKEN": "$(MIXPANEL_TOKEN)",

      "FirebaseAutomaticScreenReportingEnabled": false,

      "NSAppTransportSecurity": [
        "NSAllowsArbitraryLoads": true
      ],
      "UIBackgroundModes": [
        "audio",
        "remote-notification"
      ],
      "UISupportedInterfaceOrientations": [
        "UIInterfaceOrientationPortrait"
      ],
      "UISupportedInterfaceOrientations~ipad": [
        "UIInterfaceOrientationPortrait",
        "UIInterfaceOrientationPortraitUpsideDown",
        "UIInterfaceOrientationLandscapeLeft",
        "UIInterfaceOrientationLandscapeRight"
      ],
      "CFBundleURLTypes": [
        [
          "CFBundleURLSchemes": ["nbs"]
        ]
      ]
    ]
  ),
  sources: .sources,
  resources: ["Resources/**", "../Localization/*.xcstrings"],
  entitlements: .file(path: "App.entitlements"),
  dependencies: [
    .safariEx(),
    .actionEx(),
    .addLinkFeature(),
    .homeFeature(),
    .linkDetailFeature(),
    .linkListFeature(),
    .myCategoryFeature(),
    .onboardingFeature(),
    .originalFeature(),
    .searchFeature(),
    .settingFeature(),
    .analyticsKit(),
    .shell()
  ]
)

let safariTarget = Target.target(
  name: TargetName.safariExtension.rawValue,
  product: .appExtension,
  infoPlist: .file(path: "SafariExtension/info.plist"),
  sources: [SourceFileGlob(stringLiteral: TargetName.safariExtension.sourcesPath)],
  resources: [
    "SafariExtension/Resources/manifest.json",
    "SafariExtension/Resources/popup.html",
    "SafariExtension/Resources/*.js",
    "SafariExtension/Resources/*.css",
    "SafariExtension/Resources/images/**",
    .folderReference(path: "SafariExtension/Resources/_locales"),
    "../Localization/InfoPlist.xcstrings"
  ],
  entitlements: .file(path: "SafariExtension.entitlements"),
  dependencies: [
    .core()
  ]
)

let shareExtensionTarget = Target.target(
  name: TargetName.shareExtension.rawValue,
  product: .appExtension,
  infoPlist: .file(path: "ShareExtension/info.plist"),
  sources: [SourceFileGlob(stringLiteral: TargetName.shareExtension.sourcesPath)],
  resources: [ResourceFileElement(stringLiteral: TargetName.shareExtension.resourcesPath), "../Localization/*.xcstrings"],
  entitlements: .file(path: "ShareExtension.entitlements"),
  dependencies: [
    .sdk(name: "UniformTypeIdentifiers", type: .framework),
    .designSystem(),
    .core()
  ]
)

let project = Project.project(
  name: Project.appName,
  targets: [
    appTarget,
    safariTarget,
    shareExtensionTarget
  ]
)
