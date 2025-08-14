//
//  Persistence.swift
//  ai-day-work
//
//  Created by 慧誉 on 2025/8/14.
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()
    
    // Add a completion handler for when the persistent stores are loaded
    static var storeLoadedCompletion: (() -> Void)?

    static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        for i in 0..<5 {
            let newTask = NSEntityDescription.insertNewObject(forEntityName: "Task", into: viewContext)
            newTask.setValue(UUID(), forKey: "id")
            newTask.setValue("Sample Task \(i + 1)", forKey: "title")
            newTask.setValue(i % 2 == 0, forKey: "isCompleted")
            newTask.setValue(Date(), forKey: "createdAt")
            newTask.setValue(Int16(i), forKey: "order")
            newTask.setValue(Date(), forKey: "updatedAt")
        }
        do {
            try viewContext.save()
        } catch {
            // Replace this implementation with code to handle the error appropriately.
            // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "ai_day_work")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        
        // Load the persistent stores asynchronously
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                // Replace this implementation with code to handle the error appropriately.
                // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.

                /*
                Typical reasons for an error here include:
                * The parent directory does not exist, cannot be created, or disallows writing.
                * The persistent store is not accessible, due to permissions or data protection when the device is locked.
                * The device is out of space.
                * The store could not be migrated to the current model version.
                Check the error message to determine what the actual problem was.
                */
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
            
            // Call the completion handler when stores are loaded
            DispatchQueue.main.async {
                PersistenceController.storeLoadedCompletion?()
            }
        })
        
        // Set up the view context properties (these don't require the stores to be loaded)
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    // MARK: - Task Operations
    
    func saveContext() {
        let context = container.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }
    
    func createTask(title: String) -> NSManagedObject {
        let context = container.viewContext
        let task = NSEntityDescription.insertNewObject(forEntityName: "Task", into: context)
        task.setValue(UUID(), forKey: "id")
        task.setValue(title, forKey: "title")
        task.setValue(false, forKey: "isCompleted")
        task.setValue(Date(), forKey: "createdAt")
        task.setValue(Date(), forKey: "updatedAt")
        task.setValue(Int16(getTaskCount()), forKey: "order")
        return task
    }
    
    func getTaskCount() -> Int {
        let context = container.viewContext
        let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "Task")
        do {
            let count = try context.count(for: fetchRequest)
            return count
        } catch {
            print("Error counting tasks: \(error)")
            return 0
        }
    }
    
    func updateTaskOrder(tasks: [NSManagedObject]) {
        // This function is now deprecated - use the safer updateTaskOrderSafely in ContentView instead
        // Keeping it for backward compatibility but it's not recommended for drag operations
        let context = container.viewContext
        context.perform {
            for (index, task) in tasks.enumerated() {
                task.setValue(Int16(index), forKey: "order")
                task.setValue(Date(), forKey: "updatedAt")
            }
            self.saveContext()
        }
    }
    
    // Thread-safe version for updating task order
    func updateTaskOrderSafely(with taskIds: [UUID], completion: @escaping (Error?) -> Void = { _ in }) {
        container.performBackgroundTask { context in
            let fetchRequest: NSFetchRequest<Task> = Task.fetchRequest()
            fetchRequest.predicate = NSPredicate(format: "id IN %@", taskIds)
            
            do {
                let tasks = try context.fetch(fetchRequest)
                let taskDict = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id ?? UUID(), $0) })
                
                for (index, taskId) in taskIds.enumerated() {
                    if let task = taskDict[taskId] {
                        task.order = Int16(index)
                        task.updatedAt = Date()
                    }
                }
                
                if context.hasChanges {
                    try context.save()
                    DispatchQueue.main.async {
                        completion(nil)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    completion(error)
                }
            }
        }
    }
}
