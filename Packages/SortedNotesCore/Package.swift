// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SortedNotesCore",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "SortedNotesCore", targets: ["SortedNotesCore"]),
    ],
    targets: [
        .target(name: "SortedNotesCore"),
        .testTarget(name: "SortedNotesCoreTests", dependencies: ["SortedNotesCore"]),
    ]
)
