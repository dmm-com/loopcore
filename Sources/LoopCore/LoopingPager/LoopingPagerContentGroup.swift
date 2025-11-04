//
//  LoopingPagerContentGroup.swift
//  LoopCore
//
//  Created by Jonny Bergström on 2025/10/27.
//

import SwiftUI

/// Indicates whether the TabView page being displayed is the regular “main” page
/// or one of the “outer” pages used for looping.
public enum LoopingPagerContentGroup {
	/// The left-side page (used for looping)
	case beforeFirst
	/// The normal page
	case main
	/// The right-side page (used for looping)
	case afterLast
}
