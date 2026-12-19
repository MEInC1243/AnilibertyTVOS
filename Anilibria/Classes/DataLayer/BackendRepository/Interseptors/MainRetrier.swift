//
//  MainRetrier 2.swift
//  Anilibria TV
//
//  Created by  ME on 18.12.2026.
//  Copyright © 2026 Иван Морозов. All rights reserved.
//



import Foundation
import Combine

final class MainRetrier: LoadRetrier {
    weak var sessionService: SessionService?
    private let appConfig: AppConfigurationRepository
    private let codes: [Int] = [401, 403]
    private var cancellables: Set<AnyCancellable> = []

    init(appConfig: AppConfigurationRepository) {
        self.appConfig = appConfig
    }

    func need(
        retry request: any BackendAPIRequest,
        baseURL: URL?,
        error: Error,
        retryNumber: Int,
        completion: @escaping RetryCompletion
    ) {
        switch error {
        case let AppError.network(code) where codes.contains(code):
            sessionService?.forceLogout()
            completion(false)

        case let error as URLError where [
            .notConnectedToInternet,
            .networkConnectionLost
        ].contains(error.code):
            completion(false)

        default:
            appConfig.updateBaseUrl(baseURL)
                .sink(
                    receiveCompletion: { result in
                        if case .failure = result {
                            completion(false)
                        }
                    },
                    receiveValue: { _ in
                        completion(true)
                    }
                )
                .store(in: &cancellables)
        }
    }
}
