//
//  PowerSyncWidgetBundle.swift
//  PowerSyncWidget
//
//  Created by Joshua Brink on 2025/09/13.
//

import WidgetKit
import SwiftUI

@main
struct PowerSyncWidgetBundle: WidgetBundle {
    var body: some Widget {
        PowerSyncWidget()
        PowerSyncWidgetControl()
    }
}
