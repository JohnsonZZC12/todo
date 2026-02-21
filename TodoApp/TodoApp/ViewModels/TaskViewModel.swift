import Foundation
import SwiftData

// MARK: - TaskViewModel

@MainActor
final class TaskViewModel: ObservableObject {

    // MARK: Published

    @Published var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @Published var searchText: String = ""

    // MARK: Private

    private let modelContext: ModelContext
    private let notifications = NotificationService.shared

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Fetch

    /// Tasks for a given day (matching dueDate calendar day).
    func tasks(for date: Date) -> [TodoTask] {
        let start = Calendar.current.startOfDay(for: date)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start)!
        let descriptor = FetchDescriptor<TodoTask>(
            predicate: #Predicate { $0.dueDate >= start && $0.dueDate < end },
            sortBy: [
                SortDescriptor(\.isCompleted),
                SortDescriptor(\.priorityRaw),
                SortDescriptor(\.createdAt)
            ]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    var todayTasks: [TodoTask] { tasks(for: selectedDate) }

    /// Filtered tasks for search
    func filteredTasks(for date: Date) -> [TodoTask] {
        let all = tasks(for: date)
        guard !searchText.isEmpty else { return all }
        return all.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
    }

    // MARK: - Stats

    func stats(for date: Date) -> DayStats {
        let all = tasks(for: date)
        let completed = all.filter { $0.isCompleted }.count
        return DayStats(date: date, total: all.count, completed: completed)
    }

    /// Returns stats for each day in the given month.
    func monthStats(year: Int, month: Int) -> [Date: DayStats] {
        var components = DateComponents(year: year, month: month, day: 1)
        guard let firstDay = Calendar.current.date(from: components),
              let range = Calendar.current.range(of: .day, in: .month, for: firstDay) else {
            return [:]
        }
        var result: [Date: DayStats] = [:]
        for day in range {
            components.day = day
            if let date = Calendar.current.date(from: components) {
                let dayStart = Calendar.current.startOfDay(for: date)
                result[dayStart] = stats(for: dayStart)
            }
        }
        return result
    }

    // MARK: - CRUD

    func addTask(
        title: String,
        notes: String = "",
        priority: TaskPriority = .medium,
        dueDate: Date,
        reminderTime: Date?
    ) {
        let task = TodoTask(
            title: title,
            notes: notes,
            priority: priority,
            dueDate: Calendar.current.startOfDay(for: dueDate),
            reminderTime: reminderTime
        )
        modelContext.insert(task)
        save()
        if reminderTime != nil { notifications.scheduleReminder(for: task) }
    }

    func updateTask(_ task: TodoTask,
                    title: String,
                    notes: String,
                    priority: TaskPriority,
                    dueDate: Date,
                    reminderTime: Date?) {
        task.title = title
        task.notes = notes
        task.priority = priority
        task.dueDate = Calendar.current.startOfDay(for: dueDate)
        task.reminderTime = reminderTime
        task.updatedAt = Date()
        save()
        notifications.removeReminder(for: task)
        if reminderTime != nil { notifications.scheduleReminder(for: task) }
    }

    func toggleComplete(_ task: TodoTask) {
        task.isCompleted.toggle()
        task.updatedAt = Date()
        save()
    }

    func deleteTask(_ task: TodoTask) {
        notifications.removeReminder(for: task)
        modelContext.delete(task)
        save()
    }

    func deleteTasks(_ indexSet: IndexSet, from tasks: [TodoTask]) {
        for index in indexSet {
            deleteTask(tasks[index])
        }
    }

    // MARK: - Persistence

    private func save() {
        try? modelContext.save()
    }
}
