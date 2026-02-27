//
//  DragDelayedTabView.swift
//  LoopCore
//
//  Created by Jonny Bergström on 2025/07/08.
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

/// A component that wraps a TabView and delays updating the page index until the drag gesture is completed.
///
/// The drag delay feature is only enabled on iOS 18 and later.
/// On earlier versions, it behaves the same as a normal TabView.
///
/// - Note: Since this component uses .simultaneousGesture,
/// be aware of potential conflicts with other gestures.
struct DragDelayedTabView<Content: View, TabStyle: TabViewStyle, IndexStyle: IndexViewStyle>: View {
	init(
		currentPageIndex: Binding<Int>,
		@ViewBuilder content: @escaping () -> Content,
		tabViewStyle: TabStyle = PageTabViewStyle(indexDisplayMode: .never),
		indexViewStyle: IndexStyle = PageIndexViewStyle(backgroundDisplayMode: .never),
		debugLog: ((String) -> Void)? = nil
	) {
		_currentPageIndex = currentPageIndex
		self.content = content
		self.tabViewStyle = tabViewStyle
		self.indexViewStyle = indexViewStyle
		self.debugLog = debugLog
	}
	
	public var body: some View {
		TabView(
			selection: selectionBinding,
			content: content
		)
		.tabViewStyle(tabViewStyle)
		.indexViewStyle(indexViewStyle)
		.if(ignorePageChangesWhileDragging, transform: { view in
			view.simultaneousGesture(dragGesture)
		})
	}
	
	@Binding private var currentPageIndex: Int
	@State private var isDragging = false
	@State private var internalSelection: Int?
	private var selectionBinding: Binding<Int> {
		Binding<Int>(
			get: { internalSelection ?? currentPageIndex },
			set: { newValue in
				if isDragging {
					internalSelection = newValue
				} else {
					currentPageIndex = newValue
				}
			}
		)
	}
	
	private let content: () -> Content
	private let debugLog: ((String) -> Void)?
	private let tabViewStyle: TabStyle
	private let indexViewStyle: IndexStyle
}

private extension DragDelayedTabView {
	var dragGesture: some Gesture {
		DragGesture()
			.onChanged { _ in
				if !isDragging {
					isDragging = true
					log("DragGesture onChanged, isDragging: \(isDragging), updating internalSelection from currentPageIndex: \(currentPageIndex)")
					internalSelection = currentPageIndex
				}
			}
			.onEnded { _ in
				if isDragging {
					isDragging = false
					log("DragGesture onEnded, isDragging: \(isDragging)")
					if let newIndex = internalSelection {
						if currentPageIndex != newIndex {
							log("DragGesture onEnded, isDragging: \(isDragging), had internalSelection so updating currentPageIndex to newIndex: \(newIndex)")
							currentPageIndex = newIndex
						}
						internalSelection = nil
					}
				}
			}
	}
	
	var ignorePageChangesWhileDragging: Bool {
		// iOS 18以降でのみドラッグ中のページ変更を無視します。
		// 古いiOSバージョンでは、ジェスチャーの動作が異なるため、この機能を無効にしています。
		if #available(iOS 18.0, *) {
			return true
		} else {
			// iOS 18未満だとDragGestureの`.onEnded`が想定通りに呼ばれないためTabViewにDragGestureを使わない。
			return false
		}
	}
	
	func log(_ message: String) {
		if let debugLog {
			debugLog("[DragDelayedTabView Log] \(message)")
		}
	}
}
