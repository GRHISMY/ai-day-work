//
//  ContentView.swift
//  ai-day-work
//
//  Created by 慧誉 on 2025/8/14.
//

import SwiftUI
import CoreData
import class ai_day_work.Task

// Create typealias to avoid conflicts with Swift's built-in Task
typealias CDTask = Task

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Task.order, ascending: true)],
        animation: .default)
    private var tasks: FetchedResults<CDTask>
    
    @State private var newTaskTitle = ""
    @State private var isAddingTask = false
    @State private var dragTask: CDTask?
    @State private var showSettings = false
    
    init() {
        // This ensures Core Data is properly initialized
        let _ = PersistenceController.shared
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Progress bar section
            progressView
                .padding(.horizontal)
                .padding(.top)
            
            // Task list
            List {
                ForEach(tasks) { task in
                    TaskRowView(task: task)
                        .onDrag {
                            dragTask = task
                            return NSItemProvider(object: NSString(string: task.id?.uuidString ?? ""))
                        }
                        .onDrop(of: [.text], delegate: TaskDropDelegate(currentTask: task, tasks: Array(tasks), moveTask: moveTask))
                }
                .onMove(perform: moveTasks)
                .onDelete(perform: deleteTasks)
            }
            .listStyle(PlainListStyle())
            
            // Add task button
            HStack {
                Button(action: {
                    isAddingTask = true
                }) {
                    Label("Add Task", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding()
                
                Button(action: {
                    showSettings = true
                }) {
                    Image(systemName: "gear")
                }
                .padding()
            }
        }
        .sheet(isPresented: $isAddingTask) {
            AddTaskView { title in
                addTask(title: title)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .frame(minWidth: 300, minHeight: 400)
    }
    
    var progressView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today's Progress")
                    .font(.headline)
                
                Spacer()
                
                Text(progressText)
                    .font(.subheadline)
                    .foregroundColor(progressColor)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background bar
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)
                        .cornerRadius(4)
                    
                    // Progress bar
                    Rectangle()
                        .fill(progressColor)
                        .frame(width: progressWidth(for: geometry.size.width), height: 8)
                        .cornerRadius(4)
                        .animation(.easeOut(duration: 0.5), value: progress)
                }
            }
            .frame(height: 8)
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
    
    private func progressWidth(for totalWidth: CGFloat) -> CGFloat {
        return totalWidth * CGFloat(progress)
    }
    
    private func addTask(title: String) {
        withAnimation {
            let task = PersistenceController.shared.createTask(title: title)
            do {
                try viewContext.save()
            } catch {
                print("Error saving task: \(error)")
            }
        }
    }
    
    private func moveTasks(from source: IndexSet, to destination: Int) {
        withAnimation {
            var taskArray = Array(tasks)
            taskArray.move(fromOffsets: source, toOffset: destination)
            PersistenceController.shared.updateTaskOrder(tasks: taskArray)
        }
    }
    
    private func moveTask(from sourceTask: CDTask, to destinationTask: CDTask) {
        guard sourceTask != destinationTask else { return }
        
        withAnimation {
            var taskArray = Array(tasks)
            guard let sourceIndex = taskArray.firstIndex(of: sourceTask),
                  let destinationIndex = taskArray.firstIndex(of: destinationTask) else { return }
            
            taskArray.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: destinationIndex)
            PersistenceController.shared.updateTaskOrder(tasks: taskArray)
        }
    }
    
    private func deleteTasks(offsets: IndexSet) {
        withAnimation {
            offsets.map { tasks[$0] }.forEach(viewContext.delete)
            do {
                try viewContext.save()
            } catch {
                print("Error deleting tasks: \(error)")
            }
        }
    }
}

struct TaskRowView: View {
    @ObservedObject var task: CDTask
    
    var body: some View {
        HStack {
            // Drag handle
            Image(systemName: "line.horizontal.3")
                .foregroundColor(.secondary)
                .padding(.trailing, 4)
                .opacity(0.5)
            
            Button(action: {
                toggleCompletion()
            }) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(task.isCompleted ? .green : .primary)
                    .font(.title2)
            }
            .buttonStyle(PlainButtonStyle())
            
            Text(task.title ?? "")
                .strikethrough(task.isCompleted)
                .foregroundColor(task.isCompleted ? .secondary : .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.clear)
        )
    }
    
    private func toggleCompletion() {
        task.isCompleted.toggle()
        task.updatedAt = Date()
        do {
            try task.managedObjectContext?.save()
        } catch {
            print("Error updating task: \(error)")
        }
    }
}

struct TaskDropDelegate: DropDelegate {
    let currentTask: CDTask
    let tasks: [CDTask]
    let moveTask: (CDTask, CDTask) -> Void
    
    func performDrop(info: DropInfo) -> Bool {
        // This method is called when the drag operation completes
        return true
    }
    
    func dropEntered(info: DropInfo) {
        // This is called when a drag operation enters this view
        // For now, we'll rely on the onMove method for reordering
    }
    
    func dropUpdated(info: DropInfo) -> DropProposal? {
        // This method determines what happens when the item is dropped
        return DropProposal(operation: .move)
    }
}

struct AddTaskView: View {
    @State private var taskTitle = ""
    var onAdd: (String) -> Void
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            VStack {
                TextField("Enter task description", text: $taskTitle)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                    .onSubmit {
                        saveTask()
                    }
                
                Spacer()
            }
            .navigationTitle("Add Task")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        saveTask()
                    }
                    .disabled(taskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding()
        }
    }
    
    private func saveTask() {
        guard !taskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        onAdd(taskTitle)
        presentationMode.wrappedValue.dismiss()
    }
}

struct SettingsView: View {
    @Environment(\.presentationMode) var presentationMode
    @AppStorage("alwaysOnTop") private var alwaysOnTop = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("Window Settings") {
                    Toggle("Always on Top", isOn: $alwaysOnTop)
                        .onChange(of: alwaysOnTop) { newValue in
                            setAlwaysOnTop(newValue)
                        }
                }
                
                Section("Startup") {
                    Toggle("Launch at Login", isOn: .constant(false))
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
        .onAppear {
            // Initialize with current window level
            if let window = NSApp.windows.first {
                alwaysOnTop = window.level == .floating
            }
        }
    }
    
    private func setAlwaysOnTop(_ enabled: Bool) {
        if let window = NSApp.windows.first {
            window.level = enabled ? .floating : .normal
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView().environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
}