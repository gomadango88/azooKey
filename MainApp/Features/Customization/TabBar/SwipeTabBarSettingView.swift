//
//  SwipeTabBarSettingView.swift
//  MainApp
//
//  Created for SwipeTabBar dedicated configuration.
//

import AzooKeyUtils
import CustardKit
import Foundation
import KeyboardViews
import SwiftUI

struct SwipeTabBarSettingView: View {
    @Binding private var manager: CustardManager
    @State private var items: [SwipeTabBarItem]
    @State private var editMode = EditMode.inactive

    init(manager: Binding<CustardManager>) {
        self._manager = manager
        let initialSetting = SwipeTabBarSettingKey.value.synchronized(
            availableCustards: manager.wrappedValue.availableCustards
        )
        self._items = State(initialValue: initialSetting.items)
    }

    private var enabledItems: [SwipeTabBarItem] {
        items.filter(\.enabled)
    }

    var body: some View {
        Form {
            Section {
                Text("キーボード上部のスワイプバーを上下にスワイプしたときに切り替えるタブの対象と順番を設定できます。タブバー本体のボタン設定とは独立して管理されます。")
            }

            Section(header: Text("現在の切り替え順")) {
                if enabledItems.count >= 2 {
                    Text(enabledItems.map { displayName(for: $0.tab) }.joined(separator: " → "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text("上下スワイプで切り替えるには、2つ以上のタブをオンにしてください。")
                        .font(.subheadline)
                        .foregroundStyle(.orange)
                }
            }

            Section(
                header: Text("対象タブと順番"),
                footer: Text("右上の「編集」または長押しドラッグで順番を入れ替えられます。上スワイプで次のタブ、下スワイプで前のタブへ切り替わります。")
            ) {
                ForEach($items) { $item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(displayName(for: item.tab))
                            if case .custom = item.tab {
                                Text("カスタムタブ")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Toggle(displayName(for: item.tab), isOn: $item.enabled)
                            .labelsHidden()
                    }
                }
                .onMove(perform: move)
            }

            Section {
                Button("デフォルトに戻す", role: .destructive) {
                    withAnimation {
                        items = SwipeTabBarSetting.default.synchronized(
                            availableCustards: manager.availableCustards
                        ).items
                    }
                }
            }
        }
        .environment(\.editMode, $editMode)
        .navigationBarTitle(Text("スワイプバーの切り替え設定"), displayMode: .inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(editMode.isEditing ? "完了" : "編集") {
                    withAnimation {
                        editMode = editMode.isEditing ? .inactive : .active
                    }
                }
            }
        }
        .onAppear {
            let synced = SwipeTabBarSettingKey.value.synchronized(
                availableCustards: manager.availableCustards
            )
            if synced.items != items {
                items = synced.items
            }
        }
        .onChange(of: items) { (_, newItems) in
            SwipeTabBarSettingKey.value = SwipeTabBarSetting(items: newItems)
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
    }

    private func displayName(for tab: TabData) -> String {
        switch tab {
        case let .system(systemTab):
            switch systemTab {
            case .user_japanese:
                "日本語（設定に従う）"
            case .user_english:
                "英語（設定に従う）"
            case .flick_japanese:
                "日本語（フリック）"
            case .flick_english:
                "英語（フリック）"
            case .flick_numbersymbols:
                "数字・記号（フリック）"
            case .qwerty_japanese:
                "日本語（ローマ字）"
            case .qwerty_english:
                "英語（ローマ字）"
            case .qwerty_numbers:
                "数字（ローマ字）"
            case .qwerty_symbols:
                "記号（ローマ字）"
            case .emoji_tab:
                "絵文字"
            case .clipboard_history_tab:
                "クリップボード履歴"
            case .last_tab:
                "直前のタブ"
            }
        case let .custom(identifier):
            if let custard = try? manager.custard(identifier: identifier) {
                custard.metadata.display_name
            } else {
                identifier
            }
        }
    }
}
