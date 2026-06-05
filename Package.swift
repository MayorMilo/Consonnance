// swift-tools-version: 5.9
// This file is only needed if you manage dependencies via SPM without Xcode.
// In Xcode: File > Add Package Dependencies and add the Supabase Swift SDK.
// URL: https://github.com/supabase/supabase-swift

import PackageDescription

let package = Package(
    name: "Consonnance",
    platforms: [.iOS(.v17)],
    dependencies: [
        .package(url: "https://github.com/supabase/supabase-swift", from: "2.0.0"),
    ],
    targets: [
        .target(
            name: "Consonnance",
            dependencies: [
                .product(name: "Supabase", package: "supabase-swift"),
            ]
        )
    ]
)
