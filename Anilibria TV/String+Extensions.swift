
import Foundation
import UIKit

extension String {

    func html2AttributedString(with cssStyle: String = "") -> NSAttributedString? {
        let str = cssStyle + self

        guard let data = str.data(using: .unicode, allowLossyConversion: true) else {
            return nil
        }

        return try? NSAttributedString(
            data: data,
            options: [.documentType: NSAttributedString.DocumentType.html],
            documentAttributes: nil
        )
    }

    func toURL() -> URL? {
        return URL(string: self)
    }
}
