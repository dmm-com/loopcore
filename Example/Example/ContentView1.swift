//
//  ContentView1.swift
//  Example
//
//  Created by Jonny Bergström on 2025/10/27.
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

struct ContentView1: View {
	var body: some View {
		ZStack {
			LinearGradient(
				colors: [
					Color(.systemBackground),
					Color.blue.opacity(0.10),
					Color(.secondarySystemBackground)
				],
				startPoint: .topLeading,
				endPoint: .bottomTrailing
			)
			.ignoresSafeArea()

			VStack(spacing: 0) {

				ZStack(alignment: .topLeading) {
					// Pages as background layer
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
								.padding(.top, 76) // space for the overlaid tab bar
								.padding(.bottom, 46) // space for the overlaid footer
							}
							.scrollIndicators(.hidden)
							.background(Color.clear)
						}
					).ignoresSafeArea()

					HStack(spacing: 10) {
						Spacer()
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
						.padding(.top, 12)
						.padding(.bottom, 8)
						.glassEffect()
						Spacer()
					}

					// Overlay: Footer pinned at bottom
					VStack {
						Spacer()
						HStack {
							Spacer()
							Text("Selected: \(tabs[selectedTab].title) • \(selectedTab + 1)/\(tabs.count)")
								.font(.footnote)
								.foregroundStyle(.secondary)
								.padding(.horizontal, 12)
								.padding(.vertical, 8)
								.glassEffect()
							Spacer()
						}
						.padding(.bottom, 12)
					}
				}
			}
		}
	}

	@State private var selectedTab: Int = 0
	@State private var tabs = Tab.generateSampleData()
}

#Preview {
	ContentView1()
}
