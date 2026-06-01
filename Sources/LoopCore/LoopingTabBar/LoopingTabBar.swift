//
//  LoopingTabBar.swift
//  LoopCore
//
//  Created by Jonny Bergström on 2025/06/09.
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

/// A tab row, looping indefinitely.
public struct LoopingTabBar<Content: View>: View {
	/// Initializes a LoopingTabBar.
	/// - Parameters:
	///   - items: An array of tabs.
	///   - selectedTab: A binding to the index of the currently selected tab.
	///   - horizontalPadding: Total horizontal padding for each tab. Half of the padding will be applied to the left, half to the right.
	///   - debug: This can be enabled when debugging this component.
	///   - indicator: The currently selected tab has an indicator that can be configured with this parameter. Set `nil` to disable the indicator.
	///   - indicatorHeight: The height of hte indicator.
	///   - tabView: The layout of each tab.
	///   - didChangeSelectedTab: A closure that will be caled as tab cahnges.
	public init(
		items: [LoopingTabBarItem],
		selectedTab: Binding<Int>,
		horizontalPadding: CGFloat = 0,
		debug: Bool = false,
		indicator: LoopingTabBarIndicator?,
		indicatorHeight: CGFloat = 2,
		@ViewBuilder tabView: @escaping (LoopingTabBarItem, Bool) -> Content,
		didChangeSelectedTab: ((Int) -> Void)? = nil
	) {
		self.items = items
		_selectedTab = selectedTab
		self.selectedViewId = ViewGroup.center.idWithSuffix(items[selectedTab.wrappedValue].id)
		self.horizontalPadding = horizontalPadding
		self.debug = debug
		self.indicator = indicator
		self.tabView = tabView
		self.didChangeSelectedTab = didChangeSelectedTab
		self.indicatorHeight = indicatorHeight
	}
	
	public var body: some View {
		ScrollViewReader { scrollProxy in
			ScrollView(.horizontal, showsIndicators: false) {
				mainHorizontalStack()
					.frame(minWidth: containerViewWidth) // Ensure at least the same size as the container
					.background {
						if enableLoop {
							ScrollViewHelper(
								isDragging: $isDragging,
								isDecelerating: $isDecelerating,
								mainContentSizeAndSpacingSize: contentViewWidth,
								debug: debug
							)
							.onAppear {
								log("Loop feature was activated.")
							}
						} else {
							EmptyView()
						}
					}
			}
			.coordinateSpace(name: coordinateSpaceName)
			.onPreferenceChange(LoopingItemXDimensionsPreferenceKey.self) { values in
				let newCenters = values.reduce([String: CGFloat]()) { partialResult, value in
					var result = partialResult
					result[value.key] = value.value.midXOnTabContent // Center position is per viewId
					return result
				}
				if newCenters != tabCentersDictionary {
					tabCentersDictionary = newCenters
				}
				let newWidths = values.reduce([Int: CGFloat]()) { partialResult, value in
					guard !partialResult.contains(where: { $0.key == value.value.index }) else {
						return partialResult
					}
					var result = partialResult
					result[value.value.index] = value.value.width // Width is per index
					return result
				}
				if newWidths != tabWidthsDictionary {
					tabWidthsDictionary = newWidths
				}
				updateVisibleItems(
					itemXDimensions: values,
					containerMinX: containerMinX,
					containerMaxX: containerMaxX
				)
				normalizeSelectedViewIdIfNeeded()
				// Animation with debounce
				indicatorUpdateTask?.cancel()
				indicatorUpdateTask = Task { @MainActor in
					try? await Task.sleep(nanoseconds: 16_000_000) // ~16ms (1 frame)
					guard !Task.isCancelled else {
						return
					}
					// Perform a one-time initial centering when geometry is available
					if !didInitialCenter, tabCentersDictionary[selectedViewId] != nil {
						scrollProxy.scrollTo(selectedViewId, anchor: .center)
						didInitialCenter = true
					}
					updateIndicator()
				}
			}
			.onAppear {
				log("onAppear")
			}
			.onChange(of: selectedViewId) { viewId in
				withAnimation {
					scrollProxy.scrollTo(viewId, anchor: .center)
				}
			}
			.onChange(of: selectedTab) { index in
				selectDestinationView(by: index)
				// Indicator
				if let indicator {
					if let duration = indicator.animationDuration {
						withAnimation(.easeInOut(duration: duration)) {
							updateIndicator()
						}
					} else {
						updateIndicator()
					}
				}
			}
			.ifLet(indicator, transform: { loopCore, unwrappedIndicator in
				loopCore
					.overlay(alignment: .bottomLeading) {
						// Show indicator for the selected viewId (only visible ones)
						if let viewId = visibleItems.first(where: { $0.hasPrefix(items[selectedTab].id) }),
						   let center = tabCentersDictionary[viewId],
						   indicatorWidth > 0 {
							unwrappedIndicator.color
								.frame(width: indicatorWidth, height: indicatorHeight)
								.offset(x: center - indicatorWidth / 2)
								.ifLet(unwrappedIndicator.animationDuration, transform: { view, duration in
									view.animation(.easeInOut(duration: duration), value: selectedTab)
								})
						} else if let center = tabCentersDictionary[selectedViewId],
								  indicatorWidth > 0 {
							unwrappedIndicator.color
								.frame(width: indicatorWidth, height: indicatorHeight)
								.offset(x: center - indicatorWidth / 2)
								.ifLet(unwrappedIndicator.animationDuration, transform: { view, duration in
									view.animation(.easeInOut(duration: duration), value: selectedTab)
								})
						}
					}
			})
			.onChange(of: containerViewWidth) { newWidth in
				log("onChange containerViewWidth: \(newWidth)")
				updateEnableLoop()
				scrollProxy.scrollTo(selectedViewId, anchor: .center)
			}
		}
		.background {
			GeometryReader { geometryForContainer in
				Color.clear
					.onAppear {
						containerViewWidth = geometryForContainer.size.width
						containerMinX = geometryForContainer.frame(in: .global).minX
						containerMaxX = geometryForContainer.frame(in: .global).maxX
						updateEnableLoop()
					}
					.onChange(of: geometryForContainer.size) { size in
						containerViewWidth = size.width
					}
					.onChange(of: geometryForContainer.frame(in: .global)) { frame in
						containerMinX = frame.minX
						containerMaxX = frame.maxX
					}
			}
		}
		.onChange(of: contentViewWidth) { width in
			log("onChange contentViewWidth: \(width)")
			updateEnableLoop()
		}
	}
	
	/// The currently selected tab
	@Binding private var selectedTab: Int
	/// The actually selected viewId
	@State private var selectedViewId: String
	// IDs of views currently visible inside the ScrollView
	@State private var visibleItems: [String] = []
	/// Content width
	@State private var contentViewWidth: CGFloat = 0
	/// Container (scroll view) width
	@State private var containerViewWidth: CGFloat = 0
	/// Container minX
	@State private var containerMinX: CGFloat = 0
	/// Container maxX
	@State private var containerMaxX: CGFloat = 0
	/// Whether looping is enabled (updated only when containerViewWidth / contentViewWidth changes, to avoid flickering from per-frame re-evaluation)
	@State private var enableLoop = false
	
	/// Task for debouncing
	@State private var indicatorUpdateTask: Task<Void, Never>?
	@State private var isDragging = false
	@State private var isDecelerating = false
	@State private var didInitialCenter = false
	private let items: [LoopingTabBarItem]
	private let horizontalPadding: CGFloat
	private let horizontalInsidePadding: CGFloat = 4.0
	private let tabView: (LoopingTabBarItem, Bool) -> Content
	private let didChangeSelectedTab: ((Int) -> Void)?
	private let debug: Bool
	/// Dictionary storing the width of each tab
	@State private var tabWidthsDictionary: [Int: CGFloat] = [:]
	@State private var indicatorWidth: CGFloat = 0
	/// Dictionary storing each viewId, including lower/center/upper
	///
	/// NOTE: X coordinates differ per duplicated cell, so suffixed viewIds are used as keys
	@State private var tabCentersDictionary: [String: CGFloat] = [:]
	@State private var indicatorOffsetX: CGFloat = 0
	private let indicatorHeight: CGFloat
	private let indicator: LoopingTabBarIndicator?
	private let coordinateSpaceName = "TabBarCoordinate"
	private enum ViewGroup: String {
		case lower
		case center
		case upper
		
		func idWithSuffix(_ viewId: String) -> String {
			"\(viewId)-\(rawValue)"
		}
		
		init(suffixedViewId: String) {
			if suffixedViewId.hasSuffix(Self.lower.rawValue) {
				self = .lower
			} else if suffixedViewId.hasSuffix(Self.center.rawValue) {
				self = .center
			} else if suffixedViewId.hasSuffix(Self.upper.rawValue) {
				self = .upper
			} else {
				fatalError("It is forbidden to pass an ViewId without a suffix.")
			}
		}
	}
}

private extension LoopingTabBar {
	/// Correct selectedViewId to the new center coordinate
	func normalizeSelectedViewIdIfNeeded() {
		// Skip while dragging or decelerating
		guard !isDragging, !isDecelerating else {
			return
		}
		// Check if only center group items are visible
		guard !visibleItems.isEmpty,
			  visibleItems.allSatisfy({ $0.hasSuffix("center") }) else {
			return
		}
		
		let baseId = items[selectedTab].id
		let centerId = ViewGroup.center.idWithSuffix(baseId)
		
		// Skip if already normalized
		if selectedViewId == centerId {
			return
		}
		
		guard selectedViewId.hasPrefix(baseId),
			  tabCentersDictionary[centerId] != nil else {
			return
		}
		
		selectedViewId = centerId
	}
	
	func log(_ message: String) {
		if debug {
			// swiftlint:disable:next disable_print
			print("[LoopingTabBar] \(message)")
		}
	}
	
	/// Determine the view to center based on the index
	func selectDestinationView(by index: Int) {
		let item = items[index]
		
		// Find a matching id among currently visible items
		let destinationViewId: String
		if let viewId = visibleItems.first(where: { $0.hasPrefix(item.id) }) {
			destinationViewId = viewId
		} else {
			// If not among visible items, fall back to `center` — possible when navigating via deeplink
			destinationViewId = ViewGroup.center.idWithSuffix(item.id)
		}
		if selectedViewId != destinationViewId {
			selectedViewId = destinationViewId
			log("Update selectedViewId: \(destinationViewId)")
		}
	}
	
	/// Update the set of visible items
	func updateVisibleItems(itemXDimensions: [String: LoopingItemXDimension], containerMinX: CGFloat, containerMaxX: CGFloat) {
		let filtered = itemXDimensions.filter { _, dimension in
			// Check whether the item overlaps with the container
			dimension.maxX >= containerMinX && dimension.minX <= containerMaxX
		}
		let items = filtered.map(\.key).sorted()
		if visibleItems != items {
			visibleItems = items
			log("Update visibleItems: \(items)")
		}
	}
	
	/// Updates the width and position of the indicator bar
	func updateIndicator() {
		guard let width = tabWidthsDictionary[selectedTab] else {
			return
		}
		indicatorWidth = width
		
		if let center = tabCentersDictionary[selectedViewId] {
			indicatorOffsetX = center - width / 2
		}
	}
	
	@ViewBuilder
	func content(
		index: Int,
		viewId: String
	) -> some View {
		VStack(spacing: 0) {
			Button(action: {
				log("select item: index=\(index), viewId=\(viewId)")
				if selectedTab != index {
					selectedTab = index
				}
				didChangeSelectedTab?(index)
			}) {
				tabView(items[index], index == selectedTab)
					.fixedSize() // Prevents the view from being compressed in some environments
					.padding(.horizontal, horizontalPadding / 2)
					.background(
						GeometryReader { geometry in
							Color.clear
								.preference(
									key: LoopingItemXDimensionsPreferenceKey.self,
									value: [viewId: LoopingItemXDimension(
										index: index,
										minX: geometry.frame(in: .global).minX,
										midXOnTabContent: geometry.frame(in: .named(coordinateSpaceName)).midX,
										maxX: geometry.frame(in: .global).maxX,
										width: geometry.size.width
									)]
								)
								.onAppear {
									// Set selected tab width on first appearance
									if index == selectedTab {
										let width = geometry.size.width
										indicatorWidth = width
										
										let centerX = geometry
											.frame(in: .named(coordinateSpaceName))
											.midX
										indicatorOffsetX = centerX - width / 2
									}
								}
						}
					)
			}
			.padding(.horizontal, horizontalInsidePadding)
			Color.clear
				.frame(height: indicatorHeight)
		}
	}
	
	func mainHorizontalStack() -> some View {
		HStack(spacing: 0) {
			// lower mirror
			if enableLoop {
				HStack(spacing: 0) {
					ForEach(0 ..< items.count, id: \.self) { index in
						let item = items[index]
						let baseId = item.id
						let suffixedId = ViewGroup.lower.idWithSuffix(baseId)
						content(index: index, viewId: suffixedId)
						//                            .background {
						//                                if debug {
						//                                    ZStack(alignment: .bottomTrailing) {
						//                                        Color.blue.opacity(0.3)
						//                                        Text("\(item.id)")
						//                                            .multilineTextAlignment(.trailing)
						//                                            .font(.system(size: 5))
						//                                    }
						//                                }
						//                            }
							.id(suffixedId)
					}
				}
			} else {
				Spacer().frame(minWidth: 0).layoutPriority(-1)
			}
			
			// center
			HStack(spacing: 0) {
				ForEach(0 ..< items.count, id: \.self) { index in
					let item = items[index]
					let baseId = item.id
					let suffixedId = ViewGroup.center.idWithSuffix(baseId)
					content(index: index, viewId: suffixedId)
					//                        .background {
					//                            if debug {
					//                                ZStack(alignment: .bottomTrailing) {
					//                                    Color.green.opacity(0.3)
					//                                    Text("\(item.id)")
					//                                        .multilineTextAlignment(.trailing)
					//                                        .font(.system(size: 5))
					//                                }
					//                            }
					//                        }
						.id(suffixedId)
				}
			}
			.background {
				GeometryReader { geometryForContent in
					Color.clear
						.onAppear {
							contentViewWidth = geometryForContent.size.width
						}
						.onChange(of: geometryForContent.size) { size in
							contentViewWidth = size.width
						}
				}
			}
			
			// upper mirror
			if enableLoop {
				HStack(spacing: 0) {
					ForEach(0 ..< items.count, id: \.self) { index in
						let item = items[index]
						let baseId = item.id
						let suffixedId = ViewGroup.upper.idWithSuffix(baseId)
						content(index: index, viewId: suffixedId)
						//                            .background {
						//                                if debug {
						//                                    ZStack(alignment: .bottomTrailing) {
						//                                        Color.red.opacity(0.3)
						//                                        Text("\(index)")
						//                                            .multilineTextAlignment(.trailing)
						//                                            .font(.system(size: 5))
						//                                    }
						//                                }
						//                            }
							.id(suffixedId)
					}
				}
			} else {
				Spacer().frame(minWidth: 0).layoutPriority(-1)
			}
		}
	}
	
	/// Re-evaluates enableLoop and updates State only when the value changes
	/// Hysteresis: prevents enableLoop from rapidly toggling when GeometryReader
	/// briefly reports a near-container-width value during layout transitions
	func updateEnableLoop() {
		// Use a 1px margin for enable/disable decision to prevent toggling due to floating-point noise
		let shouldEnable = contentViewWidth > containerViewWidth + 1
		let shouldDisable = contentViewWidth < containerViewWidth - 1
		let newValue = shouldEnable ? true : shouldDisable ? false : enableLoop
		if enableLoop != newValue {
			enableLoop = newValue
		}
	}
}

private struct ScrollViewHelper: UIViewRepresentable {
	@Binding var isDragging: Bool
	@Binding var isDecelerating: Bool
	let mainContentSizeAndSpacingSize: CGFloat
	let debug: Bool
	
	func makeCoordinator() -> Coordinator {
		Coordinator(
			isDragging: $isDragging,
			isDecelerating: $isDecelerating,
			mainContentSizeAndSpacingSize: mainContentSizeAndSpacingSize,
			debug: debug
		)
	}
	
	func makeUIView(context _: Context) -> some UIView {
		.init()
	}
	
	func updateUIView(_ uiView: UIViewType, context: Context) {
		context.coordinator.isDragging = $isDragging
		context.coordinator.isDecelerating = $isDecelerating
		context.coordinator.mainContentSizeAndSpacingSize = mainContentSizeAndSpacingSize
		if context.coordinator.isAdded {
			return
		}
		DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
			if let scrollView = uiView.superview?.superview?.superview as? UIScrollView {
				scrollView.delegate = context.coordinator
				context.coordinator.isAdded = true
			}
		}
	}
	
	class Coordinator: NSObject, UIScrollViewDelegate {
		var isDragging: Binding<Bool>
		var isDecelerating: Binding<Bool>
		var mainContentSizeAndSpacingSize: CGFloat
		var isAdded = false
		private let debug: Bool
		
		init(
			isDragging: Binding<Bool>,
			isDecelerating: Binding<Bool>,
			mainContentSizeAndSpacingSize: CGFloat,
			debug: Bool
		) {
			self.isDragging = isDragging
			self.isDecelerating = isDecelerating
			self.mainContentSizeAndSpacingSize = mainContentSizeAndSpacingSize
			self.debug = debug
		}
		
		func scrollViewWillBeginDragging(_: UIScrollView) {
			isDragging.wrappedValue = true
			isDecelerating.wrappedValue = false
		}
		
		func scrollViewDidEndDragging(_: UIScrollView, willDecelerate decelerate: Bool) {
			isDragging.wrappedValue = false
			isDecelerating.wrappedValue = decelerate
		}
		
		func scrollViewDidEndDecelerating(_: UIScrollView) {
			isDecelerating.wrappedValue = false
		}
				
		func scrollViewDidScroll(_ scrollView: UIScrollView) {
			let contentOffsetX = scrollView.contentOffset.x
			let range = mainContentSizeAndSpacingSize ... mainContentSizeAndSpacingSize * 2
			let logMessage = "[LoopingTabBar] scrollViewDidScroll, adjust offset, contentOffsetX: \(contentOffsetX), mainContentSizeAndSpacingSize: \(mainContentSizeAndSpacingSize)"
			if contentOffsetX > range.upperBound {
				if debug {
					// swiftlint:disable:next disable_print
					print("\(logMessage) -")
				}
				scrollView.contentOffset.x -= mainContentSizeAndSpacingSize
			} else if contentOffsetX <= range.lowerBound {
				if debug {
					// swiftlint:disable:next disable_print
					print("\(logMessage) +")
				}
				scrollView.contentOffset.x += mainContentSizeAndSpacingSize
			}
		}
	}
}

/// X-axis dimensions of a looping item
private struct LoopingItemXDimension: Equatable {
	let index: Int
	/// Tab start X coordinate
	let minX: CGFloat
	/// Tab center X position
	let midXOnTabContent: CGFloat
	/// Tab end X coordinate
	let maxX: CGFloat
	/// Tab width
	let width: CGFloat
}

/// X-axis dimensions for all looping items
private struct LoopingItemXDimensionsPreferenceKey: PreferenceKey {
	static let defaultValue: [String: LoopingItemXDimension] = [:]
	
	static func reduce(value: inout [String: LoopingItemXDimension], nextValue: () -> [String: LoopingItemXDimension]) {
		value.merge(nextValue()) { $1 }
	}
}

#if DEBUG
private struct TabRowForPreviews: View {
	init(
		indicator: LoopingTabBarIndicator?,
		customItems: [LoopingTabBarItem] = []
	) {
		self.indicator = indicator
		self.items = customItems.isEmpty ? Self.defaultItems() : customItems
	}
	var body: some View {
		ZStack {
			Color.black
				.ignoresSafeArea()
			VStack(spacing: 25) {
				Toggle(isOn: $debug) {
					Text("debug")
						.foregroundStyle(.white)
				}
				.padding()
				LoopingTabBar(
					items: items,
					selectedTab: $selectedTab,
					horizontalPadding: 16,
					debug: debug,
					indicator: indicator,
					tabView: { item, isSelected in
						Text(item.title)
							.foregroundStyle(isSelected ? .white : .gray)
					}
				)
			}
		}
	}
	
	private var indicator: LoopingTabBarIndicator?
	private var items: [LoopingTabBarItem]
	private static func defaultItems() -> [LoopingTabBarItem] {
		[
			LoopingTabBarItem(title: "abc"),
			LoopingTabBarItem(title: "def"),
			LoopingTabBarItem(title: "ghijk"),
			LoopingTabBarItem(title: "lmnopq"),
			LoopingTabBarItem(title: "rstuv"),
			LoopingTabBarItem(title: "xyzåäö"),
			LoopingTabBarItem(title: "ABC"),
			LoopingTabBarItem(title: "DEF"),
			LoopingTabBarItem(title: "GHIJK"),
			LoopingTabBarItem(title: "LMNOPQ"),
			LoopingTabBarItem(title: "RSTUV"),
			LoopingTabBarItem(title: "XYZÅÄÖ"),
		]
	}
	@State private var selectedTab = 0
	@State private var debug = false
}

#Preview("white indicator") {
	TabRowForPreviews(indicator: .init(color: .white))
}

#Preview("non-animating indicator") {
	TabRowForPreviews(indicator: .init(color: .white, animationDuration: nil))
}

#Preview("red indicator") {
	TabRowForPreviews(indicator: .init(color: .red))
}

#Preview("no indicator") {
	TabRowForPreviews(indicator: nil)
}

#Preview("fewer tabs") {
	TabRowForPreviews(
		indicator: .init(color: .white),
		customItems: [
			LoopingTabBarItem(title: "abc"),
			LoopingTabBarItem(title: "def"),
			LoopingTabBarItem(title: "ghijk"),
			LoopingTabBarItem(title: "lmnopq"),
			LoopingTabBarItem(title: "rstuv"),
			LoopingTabBarItem(title: "xyzåäöab"),
		]
	)
}
#endif

