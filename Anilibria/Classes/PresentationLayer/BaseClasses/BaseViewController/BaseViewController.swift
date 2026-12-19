
import Combine
import UIKit

#if os(iOS)
import SpringIndicator
#endif

class BaseViewController: UIViewController, WaitingBehavior, Loggable {

    var defaultLoggingTag: LogTag { .view }

    var subscribers = Set<AnyCancellable>()

    #if os(iOS)
    public private(set) var refreshControl: RefreshIndicator?
    private weak var refreshActivity: ActivityDisposable?

    public var statusBarStyle: UIStatusBarStyle = .default
    #endif

    deinit {
        log(.info, "[D] \(self) destroyed")
        NotificationCenter.default.removeObserver(self)
    }

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        initialize()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        initialize()
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        #if os(iOS)
        setupBackButton()
        #endif

        setupStrings()
        view.backgroundColor = .Surfaces.base
    }

    #if os(iOS)
    public override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        updateRefreshControlRect()
    }
    #endif

    func initialize() {
        Language.languageChanged
            .sink { [weak self] _ in
                self?.setupStrings()
                self?.languageDidChanged()
            }
            .store(in: &subscribers)
    }

    func setupStrings() {}

    func languageDidChanged() {}

    // MARK: - Status Bar

    #if os(iOS)

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return statusBarStyle
    }

    override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation {
        return .fade
    }

    // MARK: - Navigation

    func setupBackButton() {
        if #available(iOS 14.0, *) {
            navigationItem.backButtonDisplayMode = .minimal
        } else {
            navigationItem.backBarButtonItem = UIBarButtonItem(
                title: "",
                style: .plain,
                target: nil,
                action: nil
            )
        }
    }

    // MARK: - Keyboard

    private var addedValue: CGFloat = 0

    func addKeyboardObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    @objc private func keyboardWillShow(notification: Notification) {
        if let userInfo = notification.userInfo,
           let keyboardFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue {

            let keyboardRectangle = keyboardFrame.cgRectValue
            keyBoardWillShow(keyboardHeight: keyboardRectangle.height)
        }
    }

    @objc private func keyboardWillHide(notification: Notification) {
        keyBoardWillHide()
    }

    public func keyBoardWillShow(keyboardHeight: CGFloat) {}

    public func keyBoardWillHide() {}

    // MARK: - Orientation

    override var shouldAutorotate: Bool {
        return false
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
        return .portrait
    }

    // MARK: - Refresh

    public func addRefreshControl(
        scrollView: UIScrollView,
        color: UIColor? = nil
    ) {
        if refreshControl != nil {
            return
        }

        scrollView.alwaysBounceVertical = true

        let control = RefreshIndicator(style: .prominent)
        control.indicator.lineColor = color ?? .Text.main

        scrollView.addSubview(control)

        control.addTarget(
            self,
            action: #selector(refresh),
            for: .valueChanged
        )

        refreshControl = control
    }

    public func removeRefreshControl() {
        refreshControl?.removeFromSuperview()
        refreshControl = nil
    }

    public func updateRefreshControlRect() {
        guard let view = refreshControl?.superview else { return }
        refreshControl?.center.x = view.bounds.width / 2
    }

    public func isRefreshing() -> Bool {
        return refreshControl?.isRefreshing ?? false
    }

    @objc
    public func refresh() {
        // override me
    }

    #endif
}

#if os(iOS)
extension BaseViewController: RefreshBehavior {

    func showRefreshIndicator() -> ActivityDisposable? {
        if refreshActivity?.isDisposed == false {
            return refreshActivity
        }

        if !isRefreshing() {
            refreshControl?.startRefreshing()
        }

        return createActivity()
    }

    private func createActivity() -> ActivityDisposable? {
        let activity = ActivityHolder { [weak self] in
            self?.refreshControl?.endRefreshing()
        }

        refreshActivity = activity
        return activity
    }
}
#endif
