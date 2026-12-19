//
//  TVStubView.swift
//  Anilibria TV
//
//  Created by  ME on 19.12.2026.
//  Copyright © 2026 Иван Морозов. All rights reserved.
//



import UIKit

public final class TVStubView: UIView {

    private let rootStackView = UIStackView()
    private let contentStackView = UIStackView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()

    private var image: UIImage?
    private var iconColor: UIColor = .clear

    public var isHorizontal = false {
        didSet {
            updateLayout()
        }
    }

    public var title = "" {
        didSet {
            titleLabel.text = title
        }
    }

    public var message = "" {
        didSet {
            messageLabel.text = message
        }
    }

    public var messageLinesLimit = 0 {
        didSet {
            messageLabel.numberOfLines = messageLinesLimit
        }
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        rootStackView.axis = .vertical
        rootStackView.alignment = .center
        rootStackView.spacing = 24

        contentStackView.axis = .vertical
        contentStackView.alignment = .center
        contentStackView.spacing = 12

        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 100),
            iconView.heightAnchor.constraint(equalToConstant: 100)
        ])

        titleLabel.font = .systemFont(
            ofSize:  thirty,
            weight: .semibold
        )
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0

        messageLabel.font = .systemFont(ofSize: 22)
        messageLabel.textColor = .lightGray
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0

        contentStackView.addArrangedSubview(titleLabel)
        contentStackView.addArrangedSubview(messageLabel)

        rootStackView.addArrangedSubview(iconView)
        rootStackView.addArrangedSubview(contentStackView)

        addSubview(rootStackView)

        rootStackView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            rootStackView.centerXAnchor.constraint(equalTo: centerXAnchor),
            rootStackView.centerYAnchor.constraint(equalTo: centerYAnchor),
            rootStackView.leadingAnchor.constraint(
                greaterThanOrEqualTo: leadingAnchor,
                constant: 40
            ),
            rootStackView.trailingAnchor.constraint(
                lessThanOrEqualTo: trailingAnchor,
                constant: -40
            )
        ])

        updateImage()
    }

    private func updateLayout() {
        if isHorizontal {
            rootStackView.axis = .horizontal
            rootStackView.alignment = .center
            contentStackView.alignment = .leading
            titleLabel.textAlignment = .left
            messageLabel.textAlignment = .left
        } else {
            rootStackView.axis = .vertical
            rootStackView.alignment = .center
            contentStackView.alignment = .center
            titleLabel.textAlignment = .center
            messageLabel.textAlignment = .center
        }
    }

    public func set(image: UIImage?, color: UIColor) {
        self.image = image
        self.iconColor = color
        updateImage()
    }

    private func updateImage() {
        iconView.image = image?.withRenderingMode(.alwaysTemplate)
        iconView.tintColor = iconColor
    }
}
