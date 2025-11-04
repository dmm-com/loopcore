//
//  View+Extension.swift
//  LoopCore
//
//  Created by Jonny Bergström on 2025/10/24.
//

import SwiftUI

extension View {
	/// - Parameters:
	///   - value: An optional value that determines whether the transformation should be applied.
	///   - transform: A closure taking the original view and the unwrapped value, returning a modified content.
	/// - Returns: If the optional value is non-nil, returns the transformed content; otherwise, returns the original view.
	@ViewBuilder
	func ifLet<T, Content: View>(_ value: T?, transform: (Self, T) -> Content) -> some View {
		if let value {
			transform(self, value)
		} else {
			self
		}
	}
	
	/// - Parameters:
	///   - value: An boolean that determines whether the transformation should be applied.
	///   - transform: A closure taking the original view and the boolean, returning a modified content.
	/// - Returns: If the boolean is true, returns the transformed content; otherwise, returns the original view.
	@ViewBuilder
	func `if`<Content: View>(_ value: Bool, transform: (Self) -> Content) -> some View {
		if value {
			transform(self)
		} else {
			self
		}
	}
}
