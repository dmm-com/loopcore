//
//  LoopingTabBarIndicator.swift
//  LoopCore
//
//  Created by Jonny Bergström on 2025/10/24.
//

import SwiftUI

public struct LoopingTabBarIndicator {
	let color: Color
	let animationDuration: TimeInterval?
	
	/// Initializes a LoopingTabBarIndicator.
	/// - Parameters:
	///   - color: The color of the indicator.
	///   - animationDuration: On tab change, the indicator will animate with this duration. If `nil`, animation is disabled.
	public init(color: Color, animationDuration: TimeInterval? = 0.3) {
		self.color = color
		self.animationDuration = animationDuration
	}
}
