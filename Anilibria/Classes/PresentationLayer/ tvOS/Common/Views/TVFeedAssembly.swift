//
//  TVFeedAssembly.swift
//  Anilibria TV
//
//  Created by  ME on 19.12.2026.
//  Copyright © 2026 Иван Морозов. All rights reserved.
//



import UIKit
import DITranquillity

enum TVFeedAssembly {

    static func createModule() -> TVFeedViewController {

        let module = TVFeedViewController()

        let router = FeedRouter(view: module, parent: nil)

        module.handler = MainAppCoordinator.shared.container.resolve()

        module.handler.bind(
            view: module,
            router: router
        )

        return module
    }
}
