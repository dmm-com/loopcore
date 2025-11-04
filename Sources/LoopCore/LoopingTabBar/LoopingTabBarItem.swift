//
//  LoopingTabBarItem.swift
//  LoopCore
//
//  Created by 荒金 郁実 on 2025/06/11.
//

import Foundation

public struct LoopingTabBarItem: Identifiable {
	public let title: String
	public let id: String
	
	/// Initializes a LoopingTabBarItem.
	/// - Parameters:
	///   - title: The visible text of the tab.
	///   - id: The view ID of the tab. Should be unique.
	public init(title: String, id: String = UUID().uuidString) {
		self.title = title
		self.id = id
	}
}
