// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ContactsArchiver",
    platforms: [.macOS("14.4")],
    targets: [
        .target(
            name: "CSQLCipher",
            exclude: ["LICENSE.md"],
            cSettings: [
                .define("SQLITE_HAS_CODEC"),
                .define("SQLITE_TEMP_STORE", to: "2"),
                .define("SQLITE_THREADSAFE", to: "1"),
                .define("SQLITE_OMIT_LOAD_EXTENSION"),
                .define("SQLITE_EXTRA_INIT", to: "sqlcipher_extra_init"),
                .define("SQLITE_EXTRA_SHUTDOWN", to: "sqlcipher_extra_shutdown"),
                .define("HAVE_USLEEP", to: "1"),
                .define("HAVE_STDINT_H", to: "1"),
                .define("NDEBUG"),
                .define("SQLCIPHER_CRYPTO_CC"),
            ],
            linkerSettings: [.linkedFramework("Security"), .linkedFramework("Foundation")]
        ),
        .target(name: "ContactsCore", dependencies: ["CSQLCipher"]),
        .executableTarget(name: "ContactsArchiverApp", dependencies: ["ContactsCore"]),
        // Writes made-up contacts for trying the app. No real data belongs in this repo.
        .executableTarget(name: "make-demo", dependencies: ["ContactsCore"]),
        .testTarget(name: "ContactsCoreTests", dependencies: ["ContactsCore"]),
    ]
)
