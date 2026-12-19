import DITranquillity
import Foundation

final class UserRepositoryPart: DIPart {
    static func load(container: DIContainer) {
        container.register(UserRepositoryImp.init)
            .as(UserRepository.self)
            .as(Clearable.self)
            .lifetime(.single)
    }
}

protocol UserRepository: Clearable {
    func set(user: User)
    func getUser() -> User?
}

final class UserRepositoryImp: UserRepository {
    private let key: String = "USER_KEY"

    private var buffered: User?

    func set(user: User) {
        self.buffered = user

        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func getUser() -> User? {
        if let user = self.buffered {
            return user
        }

        guard let data = UserDefaults.standard.data(forKey: key),
              let user = try? JSONDecoder().decode(User.self, from: data) else {
            return nil
        }

        self.buffered = user
        return user
    }

    func clear() {
        self.buffered = nil
        UserDefaults.standard.removeObject(forKey: key)
    }
}
