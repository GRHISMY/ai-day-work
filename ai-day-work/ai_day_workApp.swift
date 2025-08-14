//
//  ai_day_workApp.swift
//  ai-day-work
//
//  Created by 慧誉 on 2025/8/14.
//

import SwiftUI
import AppKit

@main
struct ai_day_workApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var statusBarController = StatusBarController()
    
    init() {
        // Note: We can't use [weak self] here because ai_day_workApp is a struct
        // Structs don't need weak references because they're value types, not reference types
        PersistenceController.storeLoadedCompletion = {
            // The completion handler will be called on the main queue by Persistence.swift
            print("Core Data store loaded")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .onAppear {
                    // Initialize status bar after the main window appears
                    // This ensures graphics system is properly initialized
                    DispatchQueue.main.async {
                        if statusBarController.statusItem == nil {
                            statusBarController.setupStatusBar()
                        }
                    }
                }
        }
        .commands {
            CommandGroup(after: .windowSize) {
                Button("Always on Top") {
                    toggleAlwaysOnTop()
                }
                .keyboardShortcut("T", modifiers: [.command])
            }
        }
    }
    
    private func toggleAlwaysOnTop() {
        if let window = NSApp.windows.first {
            window.level = window.level == .normal ? .floating : .normal
        }
    }
}

class StatusBarController: ObservableObject {
    var statusItem: NSStatusItem?
    
    init() {
        // Delay initialization to avoid graphics system conflicts
        // Setup will be called from the main view's onAppear
    }
    
    func setupStatusBar() {
        // Check if already initialized
        guard statusItem == nil else { return }
        
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "list.bullet", accessibilityDescription: "Daily Work Log")
            button.action = #selector(statusBarButtonClicked)
            button.target = self
        }
    }
    
    @objc private func statusBarButtonClicked() {
        // Show the main app window when status bar button is clicked
        NSApp.activate(ignoringOtherApps: true)
    }
    
    deinit {
        if let statusItem = statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }
    }
}
