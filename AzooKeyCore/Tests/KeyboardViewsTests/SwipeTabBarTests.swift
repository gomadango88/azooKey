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

    func test_switchableTabsUsesOnlyEnabledTabsInConfiguredOrder() {
        let setting = SwipeTabBarSetting(items: [
            SwipeTabBarItem(tab: .system(.emoji_tab), enabled: true),
            SwipeTabBarItem(tab: .system(.user_japanese), enabled: false),
            SwipeTabBarItem(tab: .custom("my_custard"), enabled: true),
            SwipeTabBarItem(tab: .system(.user_english), enabled: true),
        ])
        XCTAssertEqual(
            SwipeTabBarLogic.switchableTabs(from: setting),
            [
                .system(.emoji_tab),
                .custom("my_custard"),
                .system(.user_english),
            ]
        )
    }

    func test_adjacentTabRequiresAtLeastTwoTabs() {
        XCTAssertNil(SwipeTabBarLogic.adjacentTab(in: [], currentIndex: 0, step: 1))
        XCTAssertNil(SwipeTabBarLogic.adjacentTab(in: [.system(.user_japanese)], currentIndex: 0, step: 1))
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

    func test_swipeTabBarSettingSynchronizesCustardsAndPreservesOrder() {
        let setting = SwipeTabBarSetting(items: [
            SwipeTabBarItem(tab: .custom("kept_custard"), enabled: true),
            SwipeTabBarItem(tab: .custom("deleted_custard"), enabled: true),
            SwipeTabBarItem(tab: .system(.user_english), enabled: true),
        ])
        let synced = setting.synchronized(availableCustards: ["kept_custard", "new_custard"])

        XCTAssertEqual(synced.items.first, SwipeTabBarItem(tab: .custom("kept_custard"), enabled: true))
        XCTAssertEqual(synced.items[1], SwipeTabBarItem(tab: .system(.user_english), enabled: true))
        XCTAssertFalse(synced.items.contains { $0.tab == .custom("deleted_custard") })
        XCTAssertTrue(synced.items.contains(SwipeTabBarItem(tab: .custom("new_custard"), enabled: false)))
    }

    func test_swipeTabBarSettingCodableRoundTrip() throws {
        let original = SwipeTabBarSetting(items: [
            SwipeTabBarItem(tab: .system(.user_japanese), enabled: true),
            SwipeTabBarItem(tab: .custom("custom_1"), enabled: false),
        ])
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SwipeTabBarSetting.self, from: data)
        XCTAssertEqual(decoded, original)
    }
}
