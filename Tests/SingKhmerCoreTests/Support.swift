import Foundation
import XCTest
@testable import SingKhmerCore

enum Fixtures {
    static let packageRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    static let goldenURL = packageRoot.appendingPathComponent("Fixtures/golden.lzfse")
    private static let engine = Result { try Engine(resources: packageRoot.appendingPathComponent("Resources")) }

    static func requireEngine() throws -> Engine {
        try engine.get()
    }
}
