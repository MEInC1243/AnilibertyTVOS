
import Foundation

extension UserDefaults {

    subscript<T>(key: String) -> T? {
        get {
            return object(forKey: key) as? T
        }
        set {
            set(newValue, forKey: key)
        }
    }
}
