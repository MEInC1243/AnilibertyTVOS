
import UIKit

public class CollectionContext {
    private var registeredCells: Set<String> = []
    private var registeredSupplementaries: [String: Set<String>] = [:]
    private weak var collectioView: UICollectionView?

    init(_ collectionView: UICollectionView) {
        self.collectioView = collectionView
    }

    private func nibName(for type: Any.Type) -> String {
        let baseName = String(describing: type)

        #if os(tvOS)
        let tvOSName = "TV\(baseName)"
        if Bundle.main.path(forResource: tvOSName, ofType: "nib") != nil {
            return tvOSName
        }
        #endif

        return baseName
    }

    public func dequeueReusableCell<CellType: UICollectionViewCell>(
        type: CellType.Type,
        for indexPath: IndexPath
    ) -> CellType {
        let identifier = String(describing: type)

        if !registeredCells.contains(identifier) {
            collectioView?.register(
                CellType.self,
                forCellWithReuseIdentifier: identifier
            )
            registeredCells.insert(identifier)
        }

        guard let cell = collectioView?
            .dequeueReusableCell(
                withReuseIdentifier: identifier,
                for: indexPath
            ) as? CellType else {
            preconditionFailure("collectionView is nil or cell not registered")
        }

        return cell
    }

    public func dequeueReusableNibCell<CellType: UICollectionViewCell>(
        type: CellType.Type,
        for indexPath: IndexPath
    ) -> CellType {
        let identifier = String(describing: type)

        if !registeredCells.contains(identifier) {
            let nib = UINib(
                nibName: nibName(for: type),
                bundle: Bundle.main
            )

            collectioView?.register(
                nib,
                forCellWithReuseIdentifier: identifier
            )

            registeredCells.insert(identifier)
        }

        guard let cell = collectioView?
            .dequeueReusableCell(
                withReuseIdentifier: identifier,
                for: indexPath
            ) as? CellType else {
            preconditionFailure("collectionView is nil or cell not registered")
        }

        return cell
    }

    public func dequeueReusableSupplementaryView<ViewType: UICollectionReusableView>(
        type: ViewType.Type,
        ofKind value: String,
        for indexPath: IndexPath
    ) -> ViewType {
        let identifier = String(describing: type)

        if registeredSupplementaries[value]?.contains(identifier) != true {
            collectioView?.register(
                ViewType.self,
                forSupplementaryViewOfKind: value,
                withReuseIdentifier: identifier
            )
            registeredSupplementaries[value, default: []].insert(identifier)
        }

        guard let result = collectioView?
            .dequeueReusableSupplementaryView(
                ofKind: value,
                withReuseIdentifier: identifier,
                for: indexPath
            ) as? ViewType else {
            preconditionFailure("collectionView is nil or SupplementaryView not registered")
        }

        return result
    }

    public func dequeueReusableNibSupplementaryView<ViewType: UICollectionReusableView>(
        type: ViewType.Type,
        ofKind value: String,
        for indexPath: IndexPath
    ) -> ViewType {
        let identifier = String(describing: type)

        if registeredSupplementaries[value]?.contains(identifier) != true {
            let nib = UINib(
                nibName: nibName(for: type),
                bundle: Bundle.main
            )

            collectioView?.register(
                nib,
                forSupplementaryViewOfKind: value,
                withReuseIdentifier: identifier
            )

            registeredSupplementaries[value, default: []].insert(identifier)
        }

        guard let result = collectioView?
            .dequeueReusableSupplementaryView(
                ofKind: value,
                withReuseIdentifier: identifier,
                for: indexPath
            ) as? ViewType else {
            preconditionFailure("collectionView is nil or SupplementaryView not registered")
        }

        return result
    }

    func checkVisiblility(for cell: UICollectionViewCell?) -> Bool {
        guard let cell else { return false }
        return collectioView?.visibleCells.contains(cell) == true
    }
}
