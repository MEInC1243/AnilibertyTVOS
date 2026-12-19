//
//  TVBaseViewController.swift
//  Anilibria TV
//
//  Created by  ME on 19.12.2026.
//  Copyright © 2026 Иван Морозов. All rights reserved.
//



import UIKit

class TVBaseViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = UIColor(
            red: 0.055,
            green: 0.063,
            blue: 0.09,
            alpha: 1
        )
    }

    override var preferredFocusEnvironments: [UIFocusEnvironment] {
        return view.subviews
    }
}
