
import DITranquillity
import Kingfisher
import Combine
import Foundation

final class AppConfigurationRepositoryPart: DIPart {
    static func load(container: DIContainer) {
        container.register(AppConfigurationRepositoryImp.init)
            .as(AppConfigurationRepository.self)
            .lifetime(.single)
    }
}

protocol AppConfigurationRepository: AnyObject {
    func fetchBaseImageUrl() -> AnyPublisher<URL, Error>
    func fetchBaseUrl() -> AnyPublisher<URL, Error>
    func updateBaseUrl(_ baseUrl: URL?) -> AnyPublisher<URL, Error>
}

final class AppConfigurationRepositoryImp: AppConfigurationRepository {
    private let baseUrlProvider: BaseUrlProvider

    init(configRepository: ConfigRepository) {
        baseUrlProvider = BaseUrlProvider(configRepository: configRepository)
    }

    // Замена AnyPublisher.create на стандартный Combine Future
    private func asyncPublisher<T>(
        _ operation: @escaping () async throws -> T
    ) -> AnyPublisher<T, Error> {
        Deferred {
            Future<T, Error> { promise in
                Task {
                    do {
                        let result = try await operation()
                        promise(.success(result))
                    } catch {
                        promise(.failure(error))
                    }
                }
            }
        }
        .eraseToAnyPublisher()
    }

    func fetchBaseImageUrl() -> AnyPublisher<URL, Error> {
        asyncPublisher { [baseUrlProvider] in
            await baseUrlProvider.baseImageUrl
        }
        .flatMap { [weak self] url -> AnyPublisher<URL, Error> in
            guard let self else {
                return Fail(error: AppError.error(code: MRKitErrorCode.noBaseUrl))
                    .eraseToAnyPublisher()
            }

            if let url {
                return Just(url)
                    .setFailureType(to: Error.self)
                    .eraseToAnyPublisher()
            }

            return self.updateBaseUrl(nil)
        }
        .receive(on: DispatchQueue.main)
        .eraseToAnyPublisher()
    }

    func fetchBaseUrl() -> AnyPublisher<URL, Error> {
        asyncPublisher { [baseUrlProvider] in
            await baseUrlProvider.baseUrl
        }
        .flatMap { [weak self] url -> AnyPublisher<URL, Error> in
            guard let self else {
                return Fail(error: AppError.error(code: MRKitErrorCode.noBaseUrl))
                    .eraseToAnyPublisher()
            }

            if let url {
                return Just(url)
                    .setFailureType(to: Error.self)
                    .eraseToAnyPublisher()
            }

            return self.updateBaseUrl(nil)
        }
        .receive(on: DispatchQueue.main)
        .eraseToAnyPublisher()
    }

    func updateBaseUrl(_ baseUrl: URL?) -> AnyPublisher<URL, Error> {
        asyncPublisher { [baseUrlProvider] in
            try await baseUrlProvider.next(for: baseUrl)
        }
        .receive(on: DispatchQueue.main)
        .eraseToAnyPublisher()
    }
}

actor BaseUrlProvider {
    private var activeTask: Task<URL, Error>?
    private let configRepository: ConfigRepository

    private var currentConfigData: AniConfigInfo
    private var infoItem: AniConfigInfo.Item?

    private var isOutdated: Bool {
        currentConfigData.isOutdated
    }

    var baseUrl: URL? {
        infoItem?.address.baseUrl
    }

    var baseImageUrl: URL? {
        infoItem?.address.baseImagesUrl
    }

    init(configRepository: ConfigRepository) {
        self.configRepository = configRepository
        currentConfigData = configRepository.getConfig()
        infoItem = currentConfigData.topPriorityItem()
    }

    func next(for url: URL?) async throws -> URL {
        if let task = activeTask {
            return try await task.value
        }

        let task = Task {
            try await fetch(with: url)
        }

        activeTask = task
        defer { activeTask = nil }

        return try await task.value
    }

    private func fetch(with url: URL?) async throws -> URL {
        if let baseUrl, url != baseUrl {
            return baseUrl
        }

        if isOutdated {
            do {
                let (data, _) = try await URLSession.shared.data(from: URLS.config)
                let config = try JSONDecoder().decode(AniConfig.self, from: data)

                // Работаем с локальной копией, затем записываем её в actor.
                var updatedConfig = currentConfigData
                updatedConfig.update(with: config)
                currentConfigData = updatedConfig

                configRepository.set(config: updatedConfig)
                infoItem = updatedConfig.topPriorityItem()
            } catch {
                try extractAlternative()
            }
        } else {
            try extractAlternative()
        }

        if let url = baseUrl {
            return url
        }

        throw AppError.error(code: MRKitErrorCode.noBaseUrl)
    }

    private func extractAlternative() throws {
        var updatedConfig = currentConfigData

        guard var item = infoItem else {
            return
        }

        let count = updatedConfig.items.count

        if count <= 1 {
            throw AppError.error(code: MRKitErrorCode.noAlternative)
        }

        updatedConfig.items.remove(item)
        item.priority -= count
        updatedConfig.items.insert(item)

        currentConfigData = updatedConfig
        configRepository.set(config: updatedConfig)
        infoItem = updatedConfig.topPriorityItem()
    }
}
