//
//  SwipeTabBar.swift
//  azooKey
//
//  Created for FlickBar-style swipeable tab bar replacement.
//

import CustardKit
import Foundation
import SwiftUI

enum SwipeTabBarGestureAction: Equatable, Sendable {
    case tap
    case swipeUp
    case swipeDown
    case swipeLeft
    case swipeRight
}

enum SwipeTabBarLogic {
    static let swipeThreshold: CGFloat = 18

    static let fallbackTabs: [TabData] = [
        .system(.user_japanese),
        .system(.user_english),
        .system(.flick_numbersymbols),
        .system(.emoji_tab),
    ]

    static func classifyGesture(translation: CGSize, threshold: CGFloat = swipeThreshold) -> SwipeTabBarGestureAction {
        let dx = translation.width
        let dy = translation.height
        if abs(dx) < threshold && abs(dy) < threshold {
            return .tap
        }
        if abs(dy) >= abs(dx) {
            return dy < 0 ? .swipeUp : .swipeDown
        } else {
            return dx < 0 ? .swipeLeft : .swipeRight
        }
    }

    static func switchableTabs(from data: TabBarData) -> [TabData] {
        var result: [TabData] = []
        for item in data.items {
            for action in item.actions {
                if case let .moveTab(tabData) = action {
                    if case .system(.last_tab) = tabData {
                        continue
                    }
                    if !result.contains(tabData) {
                        result.append(tabData)
                    }
                }
            }
        }
        if result.count >= 2 {
            return result
        }
        return fallbackTabs
    }

    static func adjacentTab(in tabs: [TabData], currentIndex: Int?, step: Int) -> TabData? {
        guard !tabs.isEmpty else {
            return nil
        }
        let baseIndex = currentIndex ?? 0
        let count = tabs.count
        let nextIndex = ((baseIndex + step) % count + count) % count
        return tabs[nextIndex]
    }
}

@MainActor
struct SwipeTabBar<Extension: ApplicationSpecificKeyboardViewExtension>: View {
    static var height: CGFloat { 16 }

    @Environment(Extension.Theme.self) private var theme
    @Environment(\.userActionManager) private var action
    @EnvironmentObject private var variableStates: VariableStates

    @State private var dragOffset: CGSize = .zero
    @State private var isDragging = false

    private var tabBarData: TabBarData {
        if let data = try? variableStates.tabManager.config.custardManager.tabbar(identifier: 0),
           !data.items.isEmpty {
            return data
        }
        return TabBarData.default
    }

    private var pillWidth: CGFloat {
        isDragging ? 56 : 44
    }

    private var pillOpacity: Double {
        if isDragging {
            return 0.85
        }
        if variableStates.barState == .tab {
            return 0.75
        }
        return 0.45
    }

    private var clampedOffset: CGSize {
        let maxHorizontal: CGFloat = 12
        let maxVertical: CGFloat = 4
        return CGSize(
            width: min(max(dragOffset.width * 0.25, -maxHorizontal), maxHorizontal),
            height: min(max(dragOffset.height * 0.25, -maxVertical), maxVertical)
        )
    }

    var body: some View {
        ZStack {
            Color.clear
            Capsule()
                .fill(theme.tabBarButtonForegroundColor.opacity(pillOpacity))
                .frame(width: pillWidth, height: 4.5)
                .offset(clampedOffset)
                .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.8), value: isDragging)
                .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.8), value: clampedOffset)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.height)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    isDragging = true
                    dragOffset = value.translation
                }
                .onEnded { value in
                    let gestureAction = SwipeTabBarLogic.classifyGesture(translation: value.translation)
                    isDragging = false
                    dragOffset = .zero
                    handleGesture(gestureAction)
                }
        )
        .accessibilityLabel("タブ切り替えバー")
        .accessibilityHint("上下にスワイプしてキーボードを切り替え、左右にスワイプして片手モード、タップで元のサイズに戻すかタブバーを開きます")
    }

    private func handleGesture(_ gestureAction: SwipeTabBarGestureAction) {
        switch gestureAction {
        case .tap:
            if variableStates.resizingState == .onehanded {
                KeyboardFeedback<Extension>.reset()
                withAnimation(.interactiveSpring()) {
                    variableStates.setResizingMode(.fullwidth)
                }
            } else {
                KeyboardFeedback<Extension>.tabOrOtherKey()
                action.registerAction(.setTabBar(.toggle), variableStates: variableStates)
            }
        case .swipeUp:
            switchTab(step: 1)
        case .swipeDown:
            switchTab(step: -1)
        case .swipeLeft:
            KeyboardFeedback<Extension>.tabOrOtherKey()
            withAnimation(.interactiveSpring()) {
                variableStates.applyOneHandedAlignment(.left)
            }
        case .swipeRight:
            KeyboardFeedback<Extension>.tabOrOtherKey()
            withAnimation(.interactiveSpring()) {
                variableStates.applyOneHandedAlignment(.right)
            }
        }
    }

    private func switchTab(step: Int) {
        let tabs = SwipeTabBarLogic.switchableTabs(from: tabBarData)
        let currentIndex = currentTabIndex(in: tabs)
        guard let targetTab = SwipeTabBarLogic.adjacentTab(in: tabs, currentIndex: currentIndex, step: step) else {
            return
        }
        KeyboardFeedback<Extension>.tabOrOtherKey()
        if variableStates.barState == .tab {
            variableStates.barState = .none
        }
        action.registerAction(.moveTab(targetTab), variableStates: variableStates)
    }

    private func currentTabIndex(in tabs: [TabData]) -> Int? {
        let currentExistential = variableStates.tabManager.existentialTab()
        let config = variableStates.tabManager.config
        return tabs.firstIndex { tabData in
            let candidate = tabData.tab(config: config)
            if variableStates.tabManager.isCurrentTab(tab: candidate) {
                return true
            }
            // KeyboardTab.ExistentialTab.== does not handle .special cases; compare explicitly
            if case let .existential(.special(candidateSpecial)) = candidate,
               case let .special(currentSpecial) = currentExistential {
                return candidateSpecial == currentSpecial
            }
            return false
        }
    }
}
