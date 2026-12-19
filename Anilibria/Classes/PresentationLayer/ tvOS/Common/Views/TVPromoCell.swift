//
//  TVPromoCell.swift
//  Anilibria TV
//
//  Created by  ME on 19.12.2026.
//  Copyright © 2026 Иван Морозов. All rights reserved.
//



import UIKit

final class TVPromoCell: UICollectionViewCell {

    private let promoView = TVPromoView()

    override init(frame: CGRect) {
        super.init(frame: frame)

        promoView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(promoView)

        NSLayoutConstraint.activate([
            promoView.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor
            ),
            promoView.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor
            ),
            promoView.topAnchor.constraint(
                equalTo: contentView.topAnchor
            ),
            promoView.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor
            )
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(_ model: PromoViewModel) {
        promoView.configure(with: model)
    }
}
