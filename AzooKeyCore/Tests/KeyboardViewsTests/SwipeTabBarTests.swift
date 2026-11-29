import CustardKit
@testable import KeyboardViews
import XCTest

final class SwipeTabBarTests: XCTestCase {
    func test_classifyGestureDetectsTapWithinThreshold() {
        XCTAssertEqual(
            SwipeTabBarLogic.classifyGesture(translation: CGSize(width: 0, height: 0)),
            .tap
        )
        XCTAssertEqual(
            SwipeTabBarLogic.classifyGesture(translation: CGSize(width: 10, height: -12)),
            .tap
        )
    }

    func test_classifyGestureDetectsVerticalSwipes() {
        XCTAssertEqual(
            SwipeTabBarLogic.classifyGesture(translation: CGSize(width: 5, height: -24)),
            .swipeUp
        )
        XCTAssertEqual(
            SwipeTabBarLogic.classifyGesture(translation: CGSize(width: -8, height: 30)),
            .swipeDown
        )
    }

    func test_classifyGestureDetectsHorizontalSwipes() {
        XCTAssertEqual(
            SwipeTabBarLogic.classifyGesture(translation: CGSize(width: -28, height: 6)),
            .swipeLeft
        )
        XCTAssertEqual(
            SwipeTabBarLogic.classifyGesture(translation: CGSize(width: 32, height: -10)),
            .swipeRight
        )
    }

    func test_switchableTabsExtractsMoveTabActionsInOrder() {
        let tabs = SwipeTabBarLogic.switchableTabs(from: TabBarData.default)
        XCTAssertEqual(
            tabs,
            [
                .system(.emoji_tab),
                .system(.user_japanese),
                .system(.user_english),
            ]
        )
    }

    func test_switchableTabsFallsBackWhenFewerThanTwoTabs() {
        let minimalData = TabBarData(
            identifier: 0,
            items: [
                TabBarItem(label: .image("keyboard.chevron.compact.down"), pinned: true, actions: [.dismissKeyboard]),
                TabBarItem(label: .text("あいう"), pinned: false, actions: [.moveTab(.system(.user_japanese))]),
            ]
        )
        XCTAssertEqual(
            SwipeTabBarLogic.switchableTabs(from: minimalData),
            SwipeTabBarLogic.fallbackTabs
        )
    }

    func test_adjacentTabWrapsCircularly() {
        let tabs: [TabData] = [
            .system(.user_japanese),
            .system(.user_english),
            .system(.emoji_tab),
        ]
        XCTAssertEqual(SwipeTabBarLogic.adjacentTab(in: tabs, currentIndex: 0, step: 1), .system(.user_english))
        XCTAssertEqual(SwipeTabBarLogic.adjacentTab(in: tabs, currentIndex: 2, step: 1), .system(.user_japanese))
        XCTAssertEqual(SwipeTabBarLogic.adjacentTab(in: tabs, currentIndex: 0, step: -1), .system(.emoji_tab))
        XCTAssertEqual(SwipeTabBarLogic.adjacentTab(in: tabs, currentIndex: nil, step: 1), .system(.user_english))
    }
}
