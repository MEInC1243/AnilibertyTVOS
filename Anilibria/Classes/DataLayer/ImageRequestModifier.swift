
import Kingfisher
import Foundation
import Combine

final class ImageRequestModifier: AsyncImageDownloadRequestModifier {
    var onDownloadTaskStarted: ((Kingfisher.DownloadTask?) -> Void)?

    private var cancellables = Set<AnyCancellable>()

    private let appConfig: AppConfigurationRepository

    init(appConfig: AppConfigurationRepository) {
        self.appConfig = appConfig
    }

    func modified(
        for request: URLRequest,
        reportModified: @escaping (URLRequest?) -> Void
    ) {
        guard
            let originalURLString = request.url?.absoluteString,
            originalURLString.hasPrefix(URLConverter.base)
        else {
            reportModified(request)
            return
        }

        appConfig.fetchBaseImageUrl()
            .sink(
                receiveCompletion: { _ in
                    // При ошибке используем исходный запрос.
                },
                receiveValue: { url in
                    var urlString = originalURLString

                    let range = urlString.startIndex..<URLConverter.base.endIndex

                    urlString.replaceSubrange(
                        range,
                        with: url.absoluteString
                    )

                    if let modifiedURL = URL(string: urlString) {
                        reportModified(URLRequest(url: modifiedURL))
                    } else {
                        reportModified(request)
                    }
                }
            )
            .store(in: &cancellables)
    }
}
