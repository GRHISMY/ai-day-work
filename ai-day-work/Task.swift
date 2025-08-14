//
//  Task.swift
//  ai-day-work
//
//  Created by Claude on 2025-08-14.
//

import Foundation
import CoreData

@objc(Task)
public class Task: NSManagedObject {
    
}

extension Task {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Task> {
        return NSFetchRequest<Task>(entityName: "Task")
    }
    
    @NSManaged public var id: UUID?
    @NSManaged public var title: String?
    @NSManaged public var isCompleted: Bool
    @NSManaged public var createdAt: Date?
    @NSManaged public var order: Int16
    @NSManaged public var updatedAt: Date?
}

extension Task: Identifiable {
    
}