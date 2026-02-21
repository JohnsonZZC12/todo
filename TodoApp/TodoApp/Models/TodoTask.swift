import Foundation
import SwiftData

// MARK: - Enums

enum TaskPriority: String, Codable, CaseIterable {
    case high = "High"
    case medium = "Medium"
    case low = "Low"

    var color: String {
        switch self {
        case .high: return "red"
        case .medium: return "orange"
        case .low: return "blue"
        }
    }

    var displayName: String { rawValue }
}

// MARK: - TodoTask Model

@Model
final class TodoTask {
    var id: UUID
    var title: String
    var notes: String
    var priorityRaw: String
    var isCompleted: Bool
    var dueDate: Date
    var reminderTime: Date?
    var createdAt: Date
    var updatedAt: Date

    /// Convenience accessor for typed priority
    var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        priority: TaskPriority = .medium,
        isCompleted: Bool = false,
        dueDate: Date = Calendar.current.startOfDay(for: Date()),
        reminderTime: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.priorityRaw = priority.rawValue
        self.isCompleted = isCompleted
        self.dueDate = dueDate
        self.reminderTime = reminderTime
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Day Stats

struct DayStats {
    let date: Date
    let total: Int
    let completed: Int

    var ratio: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }

    var ratioText: String {
        guard total > 0 else { return "—" }
        return "\(completed)/\(total)"
    }
}
