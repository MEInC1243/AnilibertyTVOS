//
//  TVFocusButton.swift
//  Anilibria TV
//
//  Created by  ME on 19.12.2026.
//  Copyright © 2026 Иван Морозов. All rights reserved.
//



import UIKit

final class TVFocusButton: UIButton {

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        backgroundColor = UIColor.white.withAlphaComponent(0.1)

        layer.cornerRadius = 14
        layer.masksToBounds = true

        titleLabel?.font = .systemFont(
            ofSize: 28,
            weight: .semibold
        )

        setTitleColor(.white, for: .normal)

        contentEdgeInsets = UIEdgeInsets(
            top: 18,
            left: 32,
            bottom: 18,
            right: 32
        )
    }

    override var isFocused: Bool {
        didSet {
            UIView.animate(withDuration: 0.2) {
                self.transform = self.isFocused
                    ? CGAffineTransform(scaleX: 1.08, y: 1.08)
                    : .identity

                self.backgroundColor = self.isFocused
                    ? UIColor.white.withAlphaComponent(0.25)
                    : UIColor.white.withAlphaComponent(0.1)
            }
        }
    }
}
