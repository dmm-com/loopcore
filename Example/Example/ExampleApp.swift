//
//  ExampleApp.swift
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

@main
struct ExampleApp: App {
	var body: some Scene {
		WindowGroup {
			TabInterface()
		}
	}
}

struct TabInterface: View {
	var body: some View {
		TabView {
			ContentView1()
				.tabItem {
					Label("Sample 1", systemImage: "1.circle")
				}
			ContentView2()
				.tabItem {
					Label("Sample 2", systemImage: "2.circle")
				}
		}
	}
}

#Preview {
	TabInterface()
}
