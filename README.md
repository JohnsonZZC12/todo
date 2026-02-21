# ToDo – iOS App MVP

A SwiftUI iOS ToDo application with phone-number passwordless authentication, daily task management, calendar statistics, and push notification reminders.

---

## Features

| Area | Details |
|------|---------|
| **Authentication** | Phone number + SMS code (passwordless). Firebase Auth integration ready; ships with a local stub for development/simulator use. |
| **Task Management** | Create / edit / delete tasks. Fields: title (required), notes (optional), priority (High / Medium / Low), due date, optional reminder time. |
| **Today View** | Shows tasks due today with a circular completion-ratio indicator (completed / total). Swipe to delete or edit. |
| **Calendar Stats** | Month view with a colour-coded completion indicator per day (green = 100 %, yellow ≥ 50 %, red < 50 %). Tap a day to see its task list inline. |
| **Reminders** | Per-task local `UNUserNotificationCenter` notifications at the chosen reminder time. Daily summary notification (configurable time in Settings). APNs device-token registration wired for Firebase Cloud Messaging server push. |
| **Offline-first** | All data stored locally with SwiftData (SQLite). Sync hook ready for Firestore once Firebase is integrated. |
| **Settings** | Account info, logout, notification toggles, daily reminder time picker. |

---

## Requirements

| Tool | Version |
|------|---------|
| Xcode | 15.0 + |
| iOS Deployment Target | 17.0 + |
| Swift | 5.9 + |

---

## How to Run

1. **Clone the repo**
   ```bash
   git clone https://github.com/JohnsonZZC12/todo.git
   cd todo/TodoApp
   ```

2. **Open in Xcode**
   ```bash
   open TodoApp.xcodeproj
   ```

3. **Select a target** – choose any iOS 17 simulator (e.g. iPhone 15) or a physical device.

4. **Build & Run** (`⌘R`).

> **Simulator note:** The stub auth service accepts any 6-digit code (e.g. `123456`) without sending a real SMS, making it fully testable on the simulator.

---

## Integrating Firebase (production)

The app is architected so that replacing the stub authentication and adding Firestore sync requires changes in exactly two places.

### 1 – Add the Firebase iOS SDK

**Using Swift Package Manager** (recommended):
- In Xcode → *File → Add Package Dependencies…*
- Enter: `https://github.com/firebase/firebase-ios-sdk`
- Add: `FirebaseAuth`, `FirebaseFirestore`, `FirebaseMessaging`

### 2 – Add `GoogleService-Info.plist`

Download the file from the [Firebase Console](https://console.firebase.google.com/) and drag it into the **TodoApp** target (tick *Copy items if needed*).

### 3 – Enable Firebase Auth

In `AuthViewModel.swift`, uncomment the `FirebaseAuthService` class and change the `AuthViewModel` initialiser to use it:

```swift
// AuthViewModel.swift
init(authService: AuthServiceProtocol = FirebaseAuthService()) { … }
```

Enable **Phone** sign-in in the Firebase Console → Authentication → Sign-in method.

### 4 – Enable Firestore Sync

After a user signs in, upload/download `TodoTask` records to/from Firestore. A suggested collection structure:

```
users/{uid}/tasks/{taskID}
  title: String
  notes: String
  priorityRaw: String
  isCompleted: Bool
  dueDate: Timestamp
  reminderTime: Timestamp?
  createdAt: Timestamp
  updatedAt: Timestamp
```

Hook the upload in `TaskViewModel` after every `save()` call, and fetch in `TodoAppApp` once `authVM.userID` becomes non-nil.

### 5 – Enable Firebase Cloud Messaging (server push)

In `AppDelegate` (add one if using UIKit lifecycle) or via `UNUserNotificationCenterDelegate`:

```swift
// When APNs returns the device token:
Messaging.messaging().apnsToken = deviceToken

// Read the FCM registration token and upload to your backend:
Messaging.messaging().token { token, error in
    // POST token to your server so it can call FCM to deliver
    // task reminders and daily summaries as server-push notifications.
}
```

Enable **Cloud Messaging** in the Firebase Console and upload your APNs Auth Key or certificate.

---

## Project Structure

```
TodoApp/
├── TodoApp.xcodeproj/
│   └── project.pbxproj
└── TodoApp/
    ├── TodoAppApp.swift          # App entry point, ModelContainer setup
    ├── ContentView.swift         # Root router (Auth ↔ MainTabView)
    ├── Info.plist
    ├── Assets.xcassets/
    ├── Models/
    │   └── TodoTask.swift        # SwiftData model + DayStats
    ├── ViewModels/
    │   ├── AuthViewModel.swift   # Phone auth state, AuthService protocol + stub
    │   └── TaskViewModel.swift   # Task CRUD, daily/monthly stats
    ├── Views/
    │   ├── Auth/
    │   │   └── AuthView.swift    # Phone input + code verification screens
    │   ├── Tasks/
    │   │   ├── TaskListView.swift     # Today view with completion ratio
    │   │   └── AddEditTaskView.swift  # Create/edit task form
    │   ├── Calendar/
    │   │   └── CalendarStatsView.swift # Month calendar + day detail
    │   └── Settings/
    │       └── SettingsView.swift     # Account info, notifications, logout
    └── Services/
        └── NotificationService.swift  # Local reminders + APNs registration
```

---

## Architecture

- **MVVM** – Views observe `@EnvironmentObject` view-models; no business logic in views.
- **SwiftData** – `@Model` class `TodoTask` persisted to the default SQLite store. No manual migration needed for MVP.
- **AuthService protocol** – Makes it trivial to swap the `StubAuthService` for `FirebaseAuthService` without changing any view code.
- **NotificationService singleton** – Centralises all `UNUserNotificationCenter` work; APNs registration token handling is a single call away from FCM integration.

---

## Backend Assumptions

| Concern | Assumption |
|---------|-----------|
| Auth provider | Firebase Authentication (Phone sign-in) |
| Database | Cloud Firestore (document-per-task under `users/{uid}/tasks/`) |
| Server push | Firebase Cloud Messaging (FCM) via APNs |
| Offline storage | SwiftData (SQLite) – no third-party dependency |
| Sync strategy | Last-write-wins on `updatedAt`; merge on next app launch after login |
