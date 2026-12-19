
import UIKit
import Combine

public final class TitleCell: UICollectionViewCell {
    @IBOutlet var titleLabel: UILabel!

    private var langSubscriber: AnyCancellable?

    func configure(_ item: TitleItem) {
        titleLabel.text = item.localizedTitle()

        langSubscriber = Language.languageChanged.sink { [weak self] in
            self?.titleLabel.text = item.localizedTitle()
        }
    }

    public override func apply(_ layoutAttributes: UICollectionViewLayoutAttributes) {
        super.apply(layoutAttributes)

        self.layer.zPosition =
            CGFloat(layoutAttributes.indexPath.section) +
            CGFloat(layoutAttributes.indexPath.row) / 1000.0
    }
}
