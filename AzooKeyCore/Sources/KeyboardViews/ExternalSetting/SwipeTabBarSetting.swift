//
//  SwipeTabBarSetting.swift
//  azooKey
//
//  Created for SwipeTabBar dedicated configuration.
//

import CustardKit
import Foundation

public struct SwipeTabBarItem: Codable, Equatable, Hashable, Sendable, Identifiable {
    public var tab: TabData
    public var enabled: Bool

    public var id: TabData {
        tab
    }

    public init(tab: TabData, enabled: Bool) {
        self.tab = tab
        self.enabled = enabled
    }

    private enum CodingKeys: String, CodingKey {
        case kind
        case identifier
        case enabled
    }

    private enum TabKind: String, Codable {
        case system
        case custom
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(TabKind.self, forKey: .kind)
        let identifier = try container.decode(String.self, forKey: .identifier)
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        switch kind {
        case .system:
            guard let systemTab = TabData.SystemTab(rawValue: identifier) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .identifier,
                    in: container,
                    debugDescription: "Unknown system tab identifier: \(identifier)"
                )
            }
            self.tab = .system(systemTab)
        case .custom:
            self.tab = .custom(identifier)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch tab {
        case let .system(systemTab):
            try container.encode(TabKind.system, forKey: .kind)
            try container.encode(systemTab.rawValue, forKey: .identifier)
        case let .custom(identifier):
            try container.encode(TabKind.custom, forKey: .kind)
            try container.encode(identifier, forKey: .identifier)
        }
        try container.encode(enabled, forKey: .enabled)
    }
}

public struct SwipeTabBarSetting: Codable, Equatable, Sendable {
    public var items: [SwipeTabBarItem]

    public init(items: [SwipeTabBarItem]) {
        self.items = items
    }

    public static let `default` = SwipeTabBarSetting(items: [
        SwipeTabBarItem(tab: .system(.user_japanese), enabled: true),
        SwipeTabBarItem(tab: .system(.user_english), enabled: true),
        SwipeTabBarItem(tab: .system(.flick_numbersymbols), enabled: true),
        SwipeTabBarItem(tab: .system(.emoji_tab), enabled: true),
        SwipeTabBarItem(tab: .system(.clipboard_history_tab), enabled: false),
        SwipeTabBarItem(tab: .system(.flick_japanese), enabled: false),
        SwipeTabBarItem(tab: .system(.flick_english), enabled: false),
        SwipeTabBarItem(tab: .system(.qwerty_japanese), enabled: false),
        SwipeTabBarItem(tab: .system(.qwerty_english), enabled: false),
        SwipeTabBarItem(tab: .system(.qwerty_numbers), enabled: false),
        SwipeTabBarItem(tab: .system(.qwerty_symbols), enabled: false),
    ])

    public var enabledTabs: [TabData] {
        items.filter(\.enabled).map(\.tab)
    }

    public func synchronized(availableCustards: [String]) -> SwipeTabBarSetting {
        let custardSet = Set(availableCustards)
        var result: [SwipeTabBarItem] = []
        var seen = Set<TabData>()

        for item in items {
            if case .system(.last_tab) = item.tab {
                continue
            }
            if case let .custom(identifier) = item.tab, !custardSet.contains(identifier) {
                continue
            }
            if seen.insert(item.tab).inserted {
                result.append(item)
            }
        }

        for defaultItem in Self.default.items where seen.insert(defaultItem.tab).inserted {
            result.append(SwipeTabBarItem(tab: defaultItem.tab, enabled: false))
        }

        for identifier in availableCustards {
            let tab: TabData = .custom(identifier)
            if seen.insert(tab).inserted {
                result.append(SwipeTabBarItem(tab: tab, enabled: false))
            }
        }

        return SwipeTabBarSetting(items: result)
    }

    public static func get(_ value: Any) -> Self? {
        if let value = value as? Data {
            let decoder = JSONDecoder()
            if let data = try? decoder.decode(Self.self, from: value) {
                return data
            }
        }
        return nil
    }
}
