import SwiftUI
import SwiftData

// MARK: - TaskListView

struct TaskListView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @EnvironmentObject private var taskVM: TaskViewModel

    @State private var showAddTask = false
    @State private var taskToEdit: TodoTask?

    private var tasks: [TodoTask] { taskVM.filteredTasks(for: taskVM.selectedDate) }
    private var stats: DayStats { taskVM.stats(for: taskVM.selectedDate) }
    private var isToday: Bool { Calendar.current.isDateInToday(taskVM.selectedDate) }

    var body: some View {
        NavigationStack {
            Group {
                if tasks.isEmpty && taskVM.searchText.isEmpty {
                    emptyState
                } else {
                    taskList
                }
            }
            .navigationTitle(isToday ? "Today" : taskVM.selectedDate.formatted(.dateTime.month().day().weekday(.wide)))
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $taskVM.searchText, prompt: "Search tasks")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { showAddTask = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddTask) {
                AddEditTaskView(date: taskVM.selectedDate)
                    .environmentObject(taskVM)
            }
            .sheet(item: $taskToEdit) { task in
                AddEditTaskView(task: task)
                    .environmentObject(taskVM)
            }
        }
    }

    // MARK: - Subviews

    private var completionHeader: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Completion")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(stats.ratioText)
                        .font(.title2.bold())
                }
                Spacer()
                CircularProgressView(ratio: stats.ratio)
                    .frame(width: 52, height: 52)
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding(.horizontal)
        .padding(.top, 4)
    }

    private var taskList: some View {
        List {
            Section {
                completionHeader
            }
            .listRowInsets(.init())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            ForEach(tasks) { task in
                TaskRowView(task: task) {
                    taskVM.toggleComplete(task)
                }
                .contentShape(Rectangle())
                .onTapGesture { taskToEdit = task }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        taskVM.deleteTask(task)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    Button { taskToEdit = task } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    .tint(.blue)
                }
            }
        }
        .listStyle(.plain)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "tray")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("No Tasks")
                .font(.title3.bold())
            Text("Tap + to add a task for this day.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Add Task") { showAddTask = true }
                .buttonStyle(.bordered)
                .tint(.accentColor)
            Spacer()
        }
    }
}

// MARK: - TaskRowView

struct TaskRowView: View {
    let task: TodoTask
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Completion button
            Button(action: onToggle) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(task.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)

            // Title + meta
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .strikethrough(task.isCompleted)
                    .foregroundStyle(task.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    PriorityBadge(priority: task.priority)

                    if let reminder = task.reminderTime {
                        Label(reminder.formatted(.dateTime.hour().minute()), systemImage: "bell.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - PriorityBadge

struct PriorityBadge: View {
    let priority: TaskPriority

    private var color: Color {
        switch priority {
        case .high:   return .red
        case .medium: return .orange
        case .low:    return .blue
        }
    }

    var body: some View {
        Text(priority.displayName)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

// MARK: - CircularProgressView

struct CircularProgressView: View {
    let ratio: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemFill), lineWidth: 5)
            Circle()
                .trim(from: 0, to: ratio)
                .stroke(
                    ratio == 1 ? Color.green : Color.accentColor,
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: ratio)
            Text("\(Int(ratio * 100))%")
                .font(.caption2.bold())
        }
    }
}

#Preview {
    let container = try! ModelContainer(for: TodoTask.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    return TaskListView()
        .environmentObject(AuthViewModel())
        .environmentObject(TaskViewModel(modelContext: container.mainContext))
        .modelContainer(container)
}
