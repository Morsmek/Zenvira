//
//  Brand.swift
//  4D2D
//
//  Copyright © 2026 4D2D contributors. All rights reserved.
//

import Foundation

// The product identity in one place, as Brand.kt is for the other apps. See docs/4d2d/BRANDING.md
enum Brand {
    static let name = "4D2D"
    static let sourceURL = URL(string: "https://github.com/Morsmek/Zenvira")!
    static let issuesURL = URL(string: "https://github.com/Morsmek/Zenvira/issues")!
    static let licenseURL = URL(string: "https://github.com/Morsmek/Zenvira/blob/HEAD/LICENSE")!
    static let thirdPartyURL = URL(string: "https://github.com/Morsmek/Zenvira/blob/HEAD/docs/dependencies/README.md")!
    static let userGuideURL = URL(string: "https://github.com/Morsmek/Zenvira/blob/HEAD/docs/guide/README.md")!
    static let serversGuideURL = URL(string: "https://github.com/Morsmek/Zenvira/blob/HEAD/docs/4d2d/SERVERS.md")!
    static let conditionsURL = URL(string: "https://github.com/Morsmek/Zenvira/blob/HEAD/PRIVACY.md")!
    static let upstreamURL = URL(string: "https://github.com/simplex-chat/simplex-chat")!
    // badges are sold and signed by SimpleX Chat Ltd: received badges are shown, but none can be bought in this app
    static let badgePurchases = false

    static func conditionsURL(commit: String) -> URL {
        URL(string: "https://github.com/Morsmek/Zenvira/blob/\(commit)/PRIVACY.md") ?? conditionsURL
    }

    static func commitURL(_ commit: String) -> URL {
        URL(string: "https://github.com/Morsmek/Zenvira/commit/\(commit)") ?? sourceURL
    }
}
