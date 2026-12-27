// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "stanford-ply",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Stanford PLY", targets: ["Stanford PLY"]),
        .library(name: "Stanford PLY Mesh", targets: ["Stanford PLY Mesh"]),
    ],
    traits: [
        .trait(name: "Mesh", description: "Conversions between a PLY document and a mesh")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/stanford-publications", branch: "main"),
        .package(url: "https://github.com/rule-codes/binary", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/mesh", branch: "main"),
        .package(url: "https://github.com/rule-codes/point", branch: "main"),
        .package(url: "https://github.com/rule-codes/polygon", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Stanford PLY",
            dependencies: [
                .product(name: "Stanford", package: "stanford-publications"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
            ]
        ),
        .target(
            name: "Stanford PLY Mesh",
            dependencies: [
                .target(name: "Stanford PLY"),
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Mesh"])),
                .product(name: "Point", package: "point", condition: .when(traits: ["Mesh"])),
                .product(name: "Polygon", package: "polygon", condition: .when(traits: ["Mesh"])),
            ]
        ),
        .testTarget(
            name: "Stanford PLY Tests",
            dependencies: [
                .target(name: "Stanford PLY"),
                .product(name: "Byte", package: "byte"),
                .product(name: "File System", package: "file-system"),
                .product(name: "File System Test Support", package: "file-system"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
                .product(name: "Process", package: "process"),
            ],
            exclude: ["Fixtures"]
        ),
        .testTarget(
            name: "Stanford PLY Mesh Tests",
            dependencies: [
                .target(name: "Stanford PLY"),
                .target(name: "Stanford PLY Mesh"),
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Mesh"])),
                .product(name: "Point", package: "point", condition: .when(traits: ["Mesh"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
