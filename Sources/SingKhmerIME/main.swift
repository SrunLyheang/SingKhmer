import Cocoa
import InputMethodKit

_ = SingKhmerInputController.self

let connectionName = Bundle.main.infoDictionary?["InputMethodConnectionName"] as? String
    ?? "SingKhmer_1_Connection"

guard let server = IMKServer(name: connectionName, bundleIdentifier: Bundle.main.bundleIdentifier) else {
    NSLog("SingKhmer: could not start the input method server (\(connectionName))")
    exit(1)
}

if Shared.store.engine == nil {
    NSLog("SingKhmer: running without a dictionary; keys will pass through unchanged")
}

NSApplication.shared.run()
