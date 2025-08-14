//
//  StatusBarView.swift
//  ai-day-work
//
//  Created by Claude on 2025-08-14.
//

import SwiftUI
import CoreData

// Create typealias to avoid conflicts with Swift's built-in Task
typealias CDTask = Task

struct StatusBarView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \CDTask.order, ascending: true)],
        animation: .default)
    private var tasks: FetchedResults<CDTask>
    
    @State private var showPopover = false
    
    var body: some View {
        Button(action: {
            showPopover.toggle()
        }) {
            Image(systemName: "list.bullet")
                .foregroundColor(.primary)
        }
        .buttonStyle(PlainButtonStyle())
        .popover(isPresented: $showPopover) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Today's Progress")
                    .font(.headline)
                
                HStack {
                    ProgressView(value: progress, total: 1.0)
                        .progressViewStyle(LinearProgressViewStyle())
                    
                    Text(progressText)
                        .font(.caption)
                        .foregroundColor(progressColor)
                        .frame(width: 40)
                }
                
                Button("Open App") {
                    showPopover = false
                    // We'll need to implement a way to show the main window
                    NSApp.activate(ignoringOtherApps: true)
                }
                .frame(maxWidth: .infinity)
            }
            .padding()
            .frame(width: 200, height: 100)
        }
    }
    
    private var progress: Double {
        guard !tasks.isEmpty else { return 0 }
        let completedTasks = tasks.filter { $0.isCompleted }.count
        return Double(completedTasks) / Double(tasks.count)
    }
    
    private var progressText: String {
        guard !tasks.isEmpty else { return "0%" }
        return "\(Int(progress * 100))%"
    }
    
    private var progressColor: Color {
        switch progress {
        case 0..<0.3:
            return .red
        case 0.3..<0.6:
            return .orange
        case 0.6..<1.0:
            return .green
        case 1.0:
            return .green
        default:
            return .gray
        }
    }
}

struct StatusBarView_Previews: PreviewProvider {
    static var previews: some View {
        StatusBarView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
}