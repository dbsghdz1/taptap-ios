//
//  Project.swift
//  Manifests
//
//  Created by 홍 on 10/15/25.
//

import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.project(
  name: Module.Core.rawValue,
  targets: [
    Target.target(
      name: Module.Core.rawValue,
      destinations: [.iPhone, .iPad, .mac],
      product: .staticFramework,
      sources: .sources,
      resources: .default,
      dependencies: [
        .designSystem()
      ]
    ),
    Target.target(
      name: "\(Module.Core.rawValue)Tests",
      product: .unitTests,
      sources: ["Tests/**"],
      dependencies: [
        .target(name: Module.Core.rawValue)
      ]
    )
  ]
)
