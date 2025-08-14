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
    @State private var isStoreLoaded = false
    
    init() {
        // Set up the completion handler to be notified when Core Data is ready
        PersistenceController.storeLoadedCompletion = {
            DispatchQueue.main.async {
                self.isStoreLoaded = true
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            if isStoreLoaded {
                ContentView()
                    .environment(\.managedObjectContext, persistenceController.container.viewContext)
            } else {
                ProgressView("Loading data...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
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
    private var statusItem: NSStatusItem?
    
    init() {
        setupStatusBar()
    }
    
    private func setupStatusBar() {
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
