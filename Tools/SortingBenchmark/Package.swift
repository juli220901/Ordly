// swift-tools-version: 6.2
import PackageDescription

// Misst die Sortierqualität mit dem echten On-Device-Sprachmodell.
// Läuft nur auf einem Mac mit macOS 26 und aktivierter Apple Intelligence:
//   swift run --package-path Tools/SortingBenchmark -c release
let package = Package(
    name: "SortingBenchmark",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(path: "../../Packages/SortedNotesCore"),
    ],
    targets: [
        .executableTarget(
            name: "SortingBenchmark",
            dependencies: [.product(name: "SortedNotesCore", package: "SortedNotesCore")]
        ),
    ]
)
