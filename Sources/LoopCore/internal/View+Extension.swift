//
//  View+Extension.swift
//  LoopCore
//
//  Created by Jonny Bergström on 2025/10/24.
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
