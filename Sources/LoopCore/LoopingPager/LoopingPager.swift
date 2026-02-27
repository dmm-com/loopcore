//
//  LoopingPager.swift
//  LoopCore
//
//  Created by Jonny Bergström on 2025/06/26.
//
//  Copyright 2026 DMM.com LLC
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  	http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.

import SwiftUI

/// Provides a pageable view and supports looping of elements.
public struct LoopingPager<Content: View>: View {
	/// Initializes a LoopingPager.
	/// - Parameters:
	///   - currentPageIndex: A binding to the index of the current page.
	///   - elementCount: The total number of elements.
	///   - content: A closure that generates the content for each page.
	///   - onChanged: A closure that is called with the index (starting from 0) corresponding to the page number.
	///   - debugLog: This closure can be used when debugging this component. Debug text meant for logging will be provided in the closure.
	public init(
		currentPageIndex: Binding<Int>,
		elementCount: Int,
		content: @escaping (Int, LoopingPagerContentGroup) -> Content,
		onChanged: ((Int) -> Void)? = nil,
		debugLog: ((String) -> Void)? = nil
	) {
		_currentPageIndex = currentPageIndex
		self.elementCount = elementCount
		self.content = content
		self.onChanged = onChanged
		self.debugLog = debugLog
	}

	public var body: some View {
		if elementCount > 0 {
			DragDelayedTabView(
				currentPageIndex: internalCurrentPageIndex,
				content: {
					// 最初のページから左へスワイプする時に出てくるページ。
					// コンテンツとして最後のページのコンテンツを表示とする。
					content(elementCount - 1, .beforeFirst)
					// The .tag() modifier assigns a unique value to each page in a TabView.
					// When you bind the TabView's selection to a variable, SwiftUI uses the .tag() values to track and update which tab is currently selected.
					// This enables programmatic tab selection and helps SwiftUI identify each tab, especially when the content is dynamic or generated in a loop.
						.tag(-1)

					// 通常のページを生成する。
					ForEach(0 ..< elementCount, id: \.self) { index in
						content(index, .main)
							.tag(index)
					}

					// 最後のページから右へスワイプする時に出てくるページ。
					// コンテンツとして最初のページのコンテンツを表示とする。
					content(0, .afterLast)
						.tag(elementCount)
				},
				debugLog: debugLog
			)
			.onChange(of: internalCurrentPageIndex.wrappedValue, perform: { newCurrentTabIndex in
				log("currentTabIndex changed to newCurrentTabIndex: \(newCurrentTabIndex)")
				if let onChanged {
					onChanged(newCurrentTabIndex)
				}
			})
		} else {
			EmptyView()
		}
	}

	@Binding private var currentPageIndex: Int
	@State private var blockPaging = false
	private let pagingBlockDuration: UInt64 = 200_000_000 // 0.2 seconds in nanoseconds
	@State private var blockingTask: Task<Void, Never>?
	private var internalCurrentPageIndex: Binding<Int> {
		Binding<Int>(
			get: {
				currentPageIndex
			},
			set: { incomingIndex in
				if blockPaging {
					// めくりをブロックする。
					let resetIndex = currentPageIndex
					log("blockPaging, so ignore set internalCurrentPageIndex/currentPageIndex, incomingIndex: \(incomingIndex), internalCurrentPageIndex: \(self.internalCurrentPageIndex.wrappedValue), currentPageIndex: \(currentPageIndex), resetIndex: \(resetIndex)")
					// 現状のindexをまたセットする。（不要かもだがとりあえず使います）
					currentPageIndex = resetIndex
					return
				}

				// インデックスを0を基準とした範囲内に制限する。
				let newIndex: Int
				let loops: Bool
				if incomingIndex < 0 {
					// 右側にループする。
					newIndex = elementCount - 1
					loops = true
				} else if incomingIndex >= elementCount {
					// 左側にループする。
					newIndex = 0
					loops = true
				} else {
					// ループしない。
					newIndex = incomingIndex
					loops = false
				}
				log("set internalCurrentPageIndex/currentPageIndex, incomingIndex: \(incomingIndex), calculated newIndex: \(newIndex), loops: \(loops)")

				if loops {
					// ループの際にユーザのフリックのジェスチャーが速い時にページが一気に2回動く現象がある。
					// そのためループする時に短い間にページのめくりを止めたいため、めくりの防止フラグを立てる。
					blockPaging = true
					blockingTask?.cancel()
					blockingTask = Task { @MainActor in
						do {
							try await Task.sleep(nanoseconds: pagingBlockDuration)
						} catch {
							// キャンセレーションは正常な動作
						}
						blockPaging = false
					}
				}

				currentPageIndex = newIndex
			}
		)
	}

	private let elementCount: Int
	private let content: (Int, LoopingPagerContentGroup) -> Content
	private let onChanged: ((Int) -> Void)?
	private let debugLog: ((String) -> Void)?
}

private extension LoopingPager {
	func log(_ message: String) {
		if let debugLog {
			debugLog("[LoopingPager Log] \(message)")
		}
	}
}

#if DEBUG
private struct TempView: View {
	@State private var currentTabIndex = 0
	@State private var logMessage: String = " "
	@State private var logFlash = false
	private let elements: [MyCarouselItem]

	init(count: Int) {
		// swiftlint:disable empty_count
		self.elements = count > 0 ? (1 ... count).map { MyCarouselItem(title: "Page \($0)") } : []
		// swiftlint:enable empty_count
	}

	struct MyCarouselItem {
		let title: String
	}

	private static func string(group: LoopingPagerContentGroup) -> String {
		let str: String
		switch group {
		case .beforeFirst:
			str = "beforeFirst"
		case .main:
			str = "main"
		case .afterLast:
			str = "afterLast"
		}
		return str
	}

	var body: some View {
		VStack(spacing: 5) {
			LoopingPager(
				currentPageIndex: $currentTabIndex,
				elementCount: elements.count,
				content: { index, group in
					ZStack {
						hueForIndex(index: index)
							.ignoresSafeArea()
						Text("\(elements[index].title) / \(elements.count) (\(Self.string(group: group)))")
					}
				},
				onChanged: { newIndex in
					logMessage = "onChanged: newIndex = \(newIndex)"
					withAnimation(.easeInOut(duration: 0.15)) {
						logFlash = true
					}
					DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
						withAnimation(.easeInOut(duration: 0.15)) {
							logFlash = false
						}
					}
				},
				debugLog: { message in
					// swiftlint:disable disable_print
					print(message)
					// swiftlint:enable disable_print
				}
			)
			if !logMessage.isEmpty {
				Text(logMessage)
					.font(.caption)
					.foregroundColor(.black)
					.padding(.top, 8)
					.opacity(logFlash ? 0.2 : 1.0)
			}
		}
	}

	private func hueForIndex(index: Int) -> Color {
		let hue = Double(index) / Double(elements.count)
		return Color(hue: hue, saturation: 0.7, brightness: 0.9)
	}
}

#Preview("5") {
	TempView(count: 5)
}

#Preview("1") {
	TempView(count: 1)
}

#Preview("10") {
	TempView(count: 10)
}

#Preview("0") {
	TempView(count: 0)
}
#endif
