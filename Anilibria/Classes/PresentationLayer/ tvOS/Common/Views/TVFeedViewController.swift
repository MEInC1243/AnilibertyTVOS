//
//  TVFeedViewController.swift
//  Anilibria TV
//
//  Created by  ME on 19.12.2026.
//  Copyright © 2026 Иван Морозов. All rights reserved.
//



import UIKit

final class TVFeedViewController: TVBaseViewController {

    var handler: FeedEventHandler!

    private var sections: [any Hashable] = []

    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 45
        layout.sectionInset = UIEdgeInsets(
            top: 40,
            left: 80,
            bottom: 60,
            right: 80
        )

        let collection = UICollectionView(
            frame: .zero,
            collectionViewLayout: layout
        )

        collection.backgroundColor = .clear
        collection.translatesAutoresizingMaskIntoConstraints = false

        collection.register(
            TVPromoCell.self,
            forCellWithReuseIdentifier: "TVPromoCell"
        )

        collection.register(
            UICollectionViewCell.self,
            forCellWithReuseIdentifier: "TVEmptyCell"
        )

        collection.dataSource = self
        collection.delegate = self

        return collection
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        setupCollectionView()

        handler.didLoad()
    }

    private func setupCollectionView() {
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),
            collectionView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),
            collectionView.topAnchor.constraint(
                equalTo: view.topAnchor
            ),
            collectionView.bottomAnchor.constraint(
                equalTo: view.bottomAnchor
            )
        ])
    }

    private func map(item: any Hashable) -> (any Hashable)? {
        switch item {
        case let model as PromoViewModel:
            return model

        case let model as SoonViewModel:
            return model

        case let items as [ActionItem]:
            return items

        case let model as TitleItem:
            return model

        default:
            return nil
        }
    }

    private func reload(items: [any Hashable]) {
        sections = items
        collectionView.reloadData()
    }
}

// MARK: UICollectionViewDataSource

extension TVFeedViewController: UICollectionViewDataSource {

    func numberOfSections(
        in collectionView: UICollectionView
    ) -> Int {
        sections.count
    }

    func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int
    ) -> Int {
        switch sections[section] {
        case let model as PromoViewModel:
            return 1

        case let model as SoonViewModel:
            return 1

        case let items as [ActionItem]:
            return items.count

        case let model as TitleItem:
            return 1

        default:
            return 0
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {

        let item = sections[indexPath.section]

        if let model = item as? PromoViewModel {
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: "TVPromoCell",
                for: indexPath
            ) as! TVPromoCell

            cell.configure(model)
            return cell
        }

        return collectionView.dequeueReusableCell(
            withReuseIdentifier: "TVEmptyCell",
            for: indexPath
        )
    }
}

// MARK: UICollectionViewDelegateFlowLayout

extension TVFeedViewController: UICollectionViewDelegateFlowLayout {

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {

        let width = collectionView.bounds.width - 160

        if sections[indexPath.section] is PromoViewModel {
            return CGSize(width: width, height: 360)
        }

        return CGSize(width: width, height: 120)
    }
}

// MARK: - FeedViewBehavior

extension TVFeedViewController: FeedViewBehavior {

    func set(items: [any Hashable]) {
        let mappedItems = items.compactMap(map)
        reload(items: mappedItems)
    }

    func showRefreshIndicator() -> ActivityDisposable? {
        return nil
    }
}
