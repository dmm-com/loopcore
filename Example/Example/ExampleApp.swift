//
//  ExampleApp.swift
//  Example
//
//  Created by Jonny Bergström on 2025/10/27.
//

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
