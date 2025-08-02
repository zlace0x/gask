//
//  gaskApp.swift
//  gask
//
//  Created by Zac Ler on 2/8/25.
//

import SwiftUI
import CoreData

@main
struct gaskApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
