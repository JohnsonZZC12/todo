import SwiftUI
import SwiftData

// MARK: - AddEditTaskView

struct AddEditTaskView: View {
    @EnvironmentObject private var taskVM: TaskViewModel
    @Environment(\.dismiss) private var dismiss

    // Existing task (nil = new task)
    var task: TodoTask?

    // Form state
    @State private var title: String
    @State private var notes: String
    @State private var priority: TaskPriority
    @State private var dueDate: Date
    @State private var hasReminder: Bool
    @State private var reminderTime: Date

    @State private var showValidationError = false

    /// Initialise for a new task on a specific date
    init(date: Date = Date()) {
        self.task = nil
        _title = State(initialValue: "")
        _notes = State(initialValue: "")
        _priority = State(initialValue: .medium)
        _dueDate = State(initialValue: Calendar.current.startOfDay(for: date))
        _hasReminder = State(initialValue: false)
        _reminderTime = State(initialValue: Calendar.current.date(
            bySettingHour: 9, minute: 0, second: 0, of: date) ?? date)
    }

    /// Initialise for editing an existing task
    init(task: TodoTask) {
        self.task = task
        _title = State(initialValue: task.title)
        _notes = State(initialValue: task.notes)
        _priority = State(initialValue: task.priority)
        _dueDate = State(initialValue: task.dueDate)
        _hasReminder = State(initialValue: task.reminderTime != nil)
        _reminderTime = State(initialValue: task.reminderTime ?? Calendar.current.date(
            bySettingHour: 9, minute: 0, second: 0, of: task.dueDate) ?? task.dueDate)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Title
                Section("Title") {
                    TextField("What needs to be done?", text: $title, axis: .vertical)
                        .lineLimit(1...3)
                }

                // Notes
                Section("Notes (optional)") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                }

                // Priority
                Section("Priority") {
                    Picker("Priority", selection: $priority) {
                        ForEach(TaskPriority.allCases, id: \.self) { p in
                            Label(p.displayName, systemImage: priorityIcon(p))
                                .tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                // Due Date
                Section("Due Date") {
                    DatePicker(
                        "Date",
                        selection: $dueDate,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                }

                // Reminder
                Section {
                    Toggle("Enable Reminder", isOn: $hasReminder)
                    if hasReminder {
                        DatePicker(
                            "Reminder Time",
                            selection: $reminderTime,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }
                } header: {
                    Text("Reminder")
                } footer: {
                    if hasReminder {
                        Text("You'll receive a notification at the selected time.")
                    }
                }
            }
            .navigationTitle(task == nil ? "New Task" : "Edit Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .alert("Title Required", isPresented: $showValidationError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Please enter a title for the task.")
            }
        }
    }

    // MARK: - Save

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            showValidationError = true
            return
        }
        let reminder = hasReminder ? reminderTime : nil
        if let task {
            taskVM.updateTask(task,
                              title: trimmed,
                              notes: notes,
                              priority: priority,
                              dueDate: dueDate,
                              reminderTime: reminder)
        } else {
            taskVM.addTask(title: trimmed,
                           notes: notes,
                           priority: priority,
                           dueDate: dueDate,
                           reminderTime: reminder)
        }
        dismiss()
    }

    // MARK: - Helpers

    private func priorityIcon(_ p: TaskPriority) -> String {
        switch p {
        case .high:   return "exclamationmark.3"
        case .medium: return "exclamationmark.2"
        case .low:    return "exclamationmark"
        }
    }
}

#Preview {
    AddEditTaskView()
        .environmentObject(TaskViewModel(modelContext: try! ModelContainer(for: TodoTask.self).mainContext))
}
