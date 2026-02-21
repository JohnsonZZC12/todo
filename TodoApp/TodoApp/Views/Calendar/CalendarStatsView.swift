import SwiftUI
import SwiftData

struct CalendarStatsView: View {
    @EnvironmentObject private var taskVM: TaskViewModel

    @State private var displayYear: Int
    @State private var displayMonth: Int
    @State private var selectedDay: Date?

    private let calendar = Calendar.current

    init() {
        let now = Date()
        _displayYear = State(initialValue: Calendar.current.component(.year, from: now))
        _displayMonth = State(initialValue: Calendar.current.component(.month, from: now))
    }

    private var monthStats: [Date: DayStats] {
        taskVM.monthStats(year: displayYear, month: displayMonth)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    monthNavigator

                    calendarGrid
                        .padding(.horizontal)

                    if let day = selectedDay {
                        DayDetailView(date: day)
                            .environmentObject(taskVM)
                            .padding(.horizontal)
                    }
                }
                .padding(.top)
            }
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Month Navigator

    private var monthNavigator: some View {
        HStack {
            Button { shiftMonth(by: -1) } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
            }
            Spacer()
            Text(monthTitle)
                .font(.title3.bold())
            Spacer()
            Button { shiftMonth(by: 1) } label: {
                Image(systemName: "chevron.right")
                    .font(.title3)
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Calendar Grid

    private var calendarGrid: some View {
        let days = daysInGrid()
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            // Weekday headers
            ForEach(weekdaySymbols, id: \.self) { symbol in
                Text(symbol)
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            // Day cells
            ForEach(days, id: \.self) { date in
                if let date {
                    DayCell(
                        date: date,
                        stats: monthStats[calendar.startOfDay(for: date)],
                        isSelected: selectedDay.map { calendar.isDate($0, inSameDayAs: date) } ?? false,
                        isToday: calendar.isDateInToday(date)
                    )
                    .onTapGesture {
                        selectedDay = date
                        taskVM.selectedDate = date
                    }
                } else {
                    Color.clear
                }
            }
        }
    }

    // MARK: - Helpers

    private var weekdaySymbols: [String] {
        calendar.veryShortWeekdaySymbols
    }

    private var monthTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        let dateComponents = DateComponents(year: displayYear, month: displayMonth, day: 1)
        let date = calendar.date(from: dateComponents) ?? Date()
        return formatter.string(from: date)
    }

    private func shiftMonth(by delta: Int) {
        let dateComponents = DateComponents(year: displayYear, month: displayMonth + delta, day: 1)
        if let date = calendar.date(from: dateComponents) {
            displayYear = calendar.component(.year, from: date)
            displayMonth = calendar.component(.month, from: date)
        }
    }

    /// Returns an array of optional Dates (nil = padding cell before first day)
    private func daysInGrid() -> [Date?] {
        var dateComponents = DateComponents(year: displayYear, month: displayMonth, day: 1)
        guard let firstDay = calendar.date(from: dateComponents),
              let range = calendar.range(of: .day, in: .month, for: firstDay) else {
            return []
        }

        // weekday index (0 = Sunday in Gregorian)
        let firstWeekday = calendar.component(.weekday, from: firstDay) - 1
        var cells: [Date?] = Array(repeating: nil, count: firstWeekday)
        for day in range {
            dateComponents.day = day
            cells.append(calendar.date(from: dateComponents))
        }
        // Pad to complete last row
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }
}

// MARK: - DayCell

private struct DayCell: View {
    let date: Date
    let stats: DayStats?
    let isSelected: Bool
    let isToday: Bool

    private var ratio: Double { stats?.ratio ?? 0 }
    private var hasActivity: Bool { (stats?.total ?? 0) > 0 }

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                // Selection / today highlight
                Circle()
                    .fill(isSelected ? Color.accentColor : isToday ? Color.accentColor.opacity(0.15) : .clear)
                    .frame(width: 32, height: 32)

                Text("\(Calendar.current.component(.day, from: date))")
                    .font(.callout.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? .white : .primary)
            }

            // Completion indicator
            if hasActivity {
                RoundedRectangle(cornerRadius: 2)
                    .fill(completionColor)
                    .frame(height: 3)
            } else {
                Spacer().frame(height: 3)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var completionColor: Color {
        guard hasActivity else { return .clear }
        if ratio == 1 { return .green }
        if ratio >= 0.5 { return .yellow }
        return .red
    }
}

// MARK: - DayDetailView

struct DayDetailView: View {
    @EnvironmentObject private var taskVM: TaskViewModel
    let date: Date

    @State private var showAddTask = false
    @State private var taskToEdit: TodoTask?

    private var tasks: [TodoTask] { taskVM.tasks(for: date) }
    private var stats: DayStats { taskVM.stats(for: date) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text(date.formatted(.dateTime.weekday(.wide).month().day()))
                        .font(.headline)
                    Text(stats.ratioText + " completed")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                CircularProgressView(ratio: stats.ratio)
                    .frame(width: 44, height: 44)
                Button { showAddTask = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                }
                .padding(.leading, 4)
            }

            if tasks.isEmpty {
                Text("No tasks for this day.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical)
            } else {
                ForEach(tasks) { task in
                    TaskRowView(task: task) { taskVM.toggleComplete(task) }
                        .onTapGesture { taskToEdit = task }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .sheet(isPresented: $showAddTask) {
            AddEditTaskView(date: date)
                .environmentObject(taskVM)
        }
        .sheet(item: $taskToEdit) { task in
            AddEditTaskView(task: task)
                .environmentObject(taskVM)
        }
    }
}

#Preview {
    CalendarStatsView()
        .environmentObject(TaskViewModel(modelContext: try! ModelContainer(for: TodoTask.self).mainContext))
}
