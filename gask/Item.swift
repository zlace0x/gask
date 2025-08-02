//
//  Item.swift
//  gask
//
//  Created by Zac Ler on 2/8/25.
//

import Foundation
import CoreData

@objc(Item)
public class Item: NSManagedObject {
    
}

extension Item {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<Item> {
        return NSFetchRequest<Item>(entityName: "Item")
    }

    @NSManaged public var timestamp: Date?
    @NSManaged public var title: String?
    @NSManaged public var isCompleted: Bool
    @NSManaged public var elapsedTime: Double

}

extension Item : Identifiable {

}

// MARK: - Computed Properties
extension Item {
    
    /// Returns a formatted string representation of the elapsed time
    var formattedElapsedTime: String {
        let minutes = Int(elapsedTime) / 60
        let seconds = Int(elapsedTime) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    /// Returns the display title with fallback to "Untitled Task"
    var displayTitle: String {
        return title?.isEmpty == false ? title! : "Untitled Task"
    }
    
    /// Returns true if the task has any recorded time
    var hasElapsedTime: Bool {
        return elapsedTime > 0
    }
    
    /// Returns the creation date or current date as fallback
    var creationDate: Date {
        return timestamp ?? Date()
    }
}

// MARK: - Core Data Lifecycle
extension Item {
    
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        // Set default values when creating a new item
        if timestamp == nil {
            timestamp = Date()
        }
        if title == nil {
            title = ""
        }
        isCompleted = false
        elapsedTime = 0.0
    }
}