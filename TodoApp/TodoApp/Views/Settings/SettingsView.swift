import SwiftUI

// MARK: - SettingsView

struct SettingsView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @ObservedObject private var notifications = NotificationService.shared

    @AppStorage("dailyReminderEnabled") private var dailyReminderEnabled = false
    @AppStorage("dailyReminderHour") private var dailyReminderHour = 21
    @AppStorage("dailyReminderMinute") private var dailyReminderMinute = 0

    @State private var showLogoutConfirm = false
    @State private var reminderTime = Calendar.current.date(
        bySettingHour: 21, minute: 0, second: 0, of: Date()) ?? Date()

    var body: some View {
        NavigationStack {
            Form {
                // Account section
                Section("Account") {
                    if let userID = authVM.userID {
                        LabeledContent("User ID") {
                            Text(String(userID.prefix(12)) + "…")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                    if let phone = authVM.phoneNumber.isEmpty ? nil : authVM.phoneNumber {
                        LabeledContent("Phone") {
                            Text(phone)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button(role: .destructive) {
                        showLogoutConfirm = true
                    } label: {
                        Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }

                // Notifications section
                Section {
                    if notifications.isAuthorized {
                        Toggle("Daily Summary Reminder", isOn: $dailyReminderEnabled)
                            .onChange(of: dailyReminderEnabled) { _, enabled in
                                handleDailySummaryToggle(enabled)
                            }

                        if dailyReminderEnabled {
                            DatePicker(
                                "Reminder Time",
                                selection: $reminderTime,
                                displayedComponents: .hourAndMinute
                            )
                            .onChange(of: reminderTime) { _, time in
                                let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
                                dailyReminderHour = comps.hour ?? 21
                                dailyReminderMinute = comps.minute ?? 0
                                NotificationService.shared.scheduleDailySummary(
                                    at: dailyReminderHour,
                                    minute: dailyReminderMinute
                                )
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Notifications are disabled.")
                                .foregroundStyle(.secondary)
                            Button("Enable Notifications") {
                                Task { await NotificationService.shared.requestAuthorization() }
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text("Notifications")
                } footer: {
                    Text("Task reminders are set individually per task. The daily summary reminds you of any incomplete tasks.")
                }

                // About section
                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Build", value: buildNumber)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .task { await NotificationService.shared.checkAuthorizationStatus() }
            .onAppear { syncReminderTime() }
            .alert("Log Out", isPresented: $showLogoutConfirm) {
                Button("Log Out", role: .destructive) { authVM.signOut() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to log out?")
            }
        }
    }

    // MARK: - Helpers

    private func handleDailySummaryToggle(_ enabled: Bool) {
        if enabled {
            Task {
                if !notifications.isAuthorized {
                    await NotificationService.shared.requestAuthorization()
                }
                NotificationService.shared.scheduleDailySummary(
                    at: dailyReminderHour,
                    minute: dailyReminderMinute
                )
            }
        } else {
            NotificationService.shared.removeDailySummary()
        }
    }

    private func syncReminderTime() {
        reminderTime = Calendar.current.date(
            bySettingHour: dailyReminderHour,
            minute: dailyReminderMinute,
            second: 0,
            of: Date()) ?? Date()
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

#Preview {
    SettingsView()
        .environmentObject(AuthViewModel())
}
