
import Foundation
import UIKit

#if os(iOS)

public protocol NibLoadableProtocol: NSObjectProtocol {
    var nibContainerView: UIView { get }
    var clearBackground: Bool { get }

    func loadNib() -> UIView?
    func setupNib()

    var nibName: String { get }
}

extension UIView {
    public var nibContainerView: UIView {
        return self
    }
}

extension NibLoadableProtocol {
    public var nibName: String {
        return String(describing: type(of: self))
    }

    public func loadNib() -> UIView? {
        let bundle = Bundle(for: type(of: self))
        let nib = UINib(nibName: nibName, bundle: bundle)
        return nib.instantiate(withOwner: self, options: nil).first as? UIView
    }

    internal func setupView(_ view: UIView?, inContainer container: UIView) {
        guard let view else { return }

        if clearBackground {
            container.backgroundColor = .clear
        }

        container.addSubview(view)
        view.frame = container.bounds
        view.autoresizingMask = [.flexibleHeight, .flexibleWidth]
    }
}

open class LoadableView: UIView, NibLoadableProtocol {
    public private(set) var view: UIView!

    public var clearBackground: Bool {
        return true
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupNib()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupNib()
    }

    open func setupNib() {
        view = loadNib()
        setupView(view, inContainer: nibContainerView)
    }
}

open class LoadableControl: UIControl, NibLoadableProtocol {
    public var clearBackground: Bool {
        return true
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupNib()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupNib()
    }

    open func setupNib() {
        setupView(loadNib(), inContainer: nibContainerView)
    }
}

#elseif os(tvOS)

// MARK: - tvOS implementation

public protocol NibLoadableProtocol: NSObjectProtocol {
    var nibContainerView: UIView { get }
    var clearBackground: Bool { get }

    func loadNib() -> UIView?
    func setupNib()

    var nibName: String { get }
}

extension UIView {
    public var nibContainerView: UIView {
        return self
    }
}

extension NibLoadableProtocol {
    public var nibName: String {
        String(describing: type(of: self))
    }

    public func loadNib() -> UIView? {
        return nil
    }

    internal func setupView(_ view: UIView?, inContainer container: UIView) {
        guard let view else { return }

        if clearBackground {
            container.backgroundColor = .clear
        }

        container.addSubview(view)
        view.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            view.topAnchor.constraint(equalTo: container.topAnchor),
            view.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
    }
}

open class LoadableView: UIView, NibLoadableProtocol {
    public private(set) var view: UIView?

    public var clearBackground: Bool {
        true
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupNib()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupNib()
    }

    open func setupNib() {
        // tvOS views are created programmatically.
    }
}

open class LoadableControl: UIControl, NibLoadableProtocol {
    public var clearBackground: Bool {
        true
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupNib()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupNib()
    }

    open func setupNib() {
        // tvOS controls are created programmatically.
    }
}

#endif
