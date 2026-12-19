
import UIKit

final class TVPromoView: UIView {

    private let imageView = UIImageView()
    private let titleLabel = UILabel()
    private let infoLabel = UILabel()

    private let adLabel = UILabel()
    private let adInfoLabel = UILabel()

    private let stackView = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        backgroundColor = UIColor.white.withAlphaComponent(0.06)
        layer.cornerRadius = 24
        clipsToBounds = true

        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true

        titleLabel.font = .systemFont(
            ofSize: 42,
            weight: .bold
        )
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2

        infoLabel.font = .systemFont(ofSize: 25)
        infoLabel.textColor = .lightGray
        infoLabel.numberOfLines = 3

        adLabel.text = "РЕКЛАМА"
        adLabel.font = .systemFont(ofSize: 18, weight: .bold)
        adLabel.textColor = .systemYellow

        adInfoLabel.font = .systemFont(ofSize: 20)
        adInfoLabel.textColor = .white

        stackView.axis = .vertical
        stackView.spacing = 18
        stackView.alignment = .leading

        [adLabel, titleLabel, infoLabel, adInfoLabel].forEach {
            stackView.addArrangedSubview($0)
        }

        [imageView, stackView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            addSubview($0)
        }

        NSLayoutConstraint.activate([
            imageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            imageView.topAnchor.constraint(equalTo: topAnchor),
            imageView.bottomAnchor.constraint(equalTo: bottomAnchor),

            stackView.leadingAnchor.constraint(
                equalTo: leadingAnchor,
                constant: 45
            ),
            stackView.trailingAnchor.constraint(
                lessThanOrEqualTo: trailingAnchor,
                constant: -45
            ),
            stackView.centerYAnchor.constraint(equalTo: centerYAnchor),
            stackView.widthAnchor.constraint(
                lessThanOrEqualTo: widthAnchor,
                multiplier: 0.65
            )
        ])

        imageView.alpha = 0.35
    }

    func configure(with model: PromoViewModel) {
        guard let item = model.items[safe: model.selectedIndex] else {
            return
        }

        infoLabel.text = item.info

        switch item.content {
        case .ad(let ad):
            titleLabel.text = ad.title
            adInfoLabel.text = ad.info
            adLabel.isHidden = false
            adInfoLabel.isHidden = false

        case .release(let series):
            titleLabel.text = series.name?.main
            adLabel.isHidden = true
            adInfoLabel.isHidden = true

        case .promo(let promo):
            titleLabel.text = promo.title
            adLabel.isHidden = true
            adInfoLabel.isHidden = true

        case nil:
            titleLabel.text = ""
            adLabel.isHidden = true
            adInfoLabel.isHidden = true
        }

        imageView.image = nil
        imageView.cancelDownloadTask()
        imageView.setImage(from: item.image)
    }
}
