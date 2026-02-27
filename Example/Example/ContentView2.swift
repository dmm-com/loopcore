//
//  ContentView2.swift
//  Example
//
//  Created by Jonny Bergström on 2026/01/26.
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
import LoopCore

private struct TopOverlayHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct ContentView2: View {
    @State private var topOverlayHeight: CGFloat = 0
    @State private var topSafeInset: CGFloat = 0

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let insetTop = proxy.safeAreaInsets.top
                Color.clear
                    .onAppear { topSafeInset = insetTop }
                    .onChange(of: insetTop) { topSafeInset = insetTop }

                LoopingPager(
                    currentPageIndex: $selectedTab,
                    elementCount: self.tabs.count,
                    content: { index, _ in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 12) {
                                LazyVStack(spacing: 8) {
                                    ForEach(Array(tabs[index].words.enumerated().map { (page: index, wordIndex: $0.offset, word: $0.element) }), id: \.wordIndex) { item in
                                        HStack {
                                            Text(item.word.capitalized)
                                                .font(.body)
                                                .foregroundStyle(.primary)
                                            Spacer()
                                        }
                                        .padding(.horizontal)
                                        .padding(.vertical, 10)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(Color(.tertiarySystemBackground))
                                        )
                                    }
                                }
                                .padding(.horizontal)
                                .padding(.bottom, 12)
                            }
                            .padding(.top, topOverlayHeight + topSafeInset) // space for the overlaid tab bar + top safe area
                        }
						.scrollIndicators(.hidden)
                    }
                )
                .ignoresSafeArea(.container, edges: [.top, .bottom])
                .safeAreaBar(edge: .top, content: {
                    LoopingTabBar(
                        items: tabs.map({ tab in
                                .init(title: tab.title, id: tab.id)
                        }),
                        selectedTab: $selectedTab,
                        horizontalPadding: 20,
                        indicator: nil,
                        tabView: { item, isSelected in
                            Text(item.title)
                                .font(.system(size: isSelected ? 20 : 18, weight: isSelected ? .bold : .semibold))
                                .foregroundStyle(isSelected ? .blue : .secondary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .contentShape(Rectangle())
                        }
                    )
                    .background(
                        GeometryReader { proxy in
                            Color.clear
                                .preference(key: TopOverlayHeightKey.self, value: proxy.size.height)
                        }
                    )
                })
				.safeAreaBar(edge: .bottom, content: {
					Text("Selected: \(tabs[selectedTab].title) • \(selectedTab + 1)/\(tabs.count)")
						.font(.footnote)
						.foregroundStyle(.secondary)
						.padding(.horizontal, 12)
						.padding(.vertical, 8)
				})
                .onPreferenceChange(TopOverlayHeightKey.self) { height in
                    topOverlayHeight = height
                }
            }
        }
    }
    
    @State private var selectedTab: Int = 0
	@State private var tabs = Tab.generateSampleData()
}

#Preview {
    ContentView2()
}
