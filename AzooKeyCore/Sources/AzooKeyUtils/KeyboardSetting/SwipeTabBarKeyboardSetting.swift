//
//  SwipeTabBarKeyboardSetting.swift
//  azooKey
//
//  Created for SwipeTabBar dedicated configuration.
//

import Foundation
import KeyboardViews
import SwiftUI

public extension StoredInUserDefault where Value == SwipeTabBarSetting {
    @MainActor static func get() -> Value? {
        if let value = SharedStore.userDefaults.value(forKey: key) {
            SwipeTabBarSetting.get(value)
        } else {
            nil
        }
    }

    @MainActor static func set(newValue: Value) {
        SharedStore.userDefaults.set(newValue.saveValue, forKey: key)
    }
}

extension SwipeTabBarSetting: Savable {
    typealias SaveValue = Data
    var saveValue: Data {
        let encoder = JSONEncoder()
        if let encodedValue = try? encoder.encode(self) {
            return encodedValue
        } else {
            return Data()
        }
    }
}

public struct SwipeTabBarSettingKey: KeyboardSettingKey, StoredInUserDefault {
    public static let title: LocalizedStringKey = "スワイプバーの切り替え設定"
    public static let explanation: LocalizedStringKey = "キーボード上部のスワイプバーを上下にスワイプしたときに切り替えるタブと順番を設定します。"
    public static let defaultValue = SwipeTabBarSetting.default
    public static let key: String = "swipe_tab_bar_setting"

    public typealias Value = SwipeTabBarSetting

    public static var value: Value {
        get {
            get() ?? defaultValue
        }
        set {
            set(newValue: newValue)
        }
    }
}

public extension KeyboardSettingKey where Self == SwipeTabBarSettingKey {
    static var swipeTabBarSetting: Self { .init() }
}
