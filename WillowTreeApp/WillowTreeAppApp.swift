//
//  WillowTreeAppApp.swift
//  WillowTreeApp
//
//  Created by Augustus Wilson on 8/24/25.
//

import SwiftUI

//@main
struct WillowTreeAppApp: App {
    var body: some Scene {
        WindowGroup {
            PracticeModeView(vm: DynamicGameViewModel())
        }
    }
}
