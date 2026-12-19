import Foundation
import SingKhmerCore

enum Shared {
    private static let bundledEngine: Engine? = {
        guard let url = Bundle.main.resourceURL else {
            NSLog("SingKhmer: dictionary is missing from the app bundle")
            return nil
        }
        do {
            let engine = try Engine(resources: url)
            NSLog("SingKhmer: loaded \(engine.index.count) spellings")
            return engine
        } catch {
            NSLog("SingKhmer: could not read dictionary: \(error)")
            return nil
        }
    }()

    static let store = UserStore(baseEngine: bundledEngine)
    static let panel = CandidatePanel()
}
