# My Task Manager

My Task Manager is a simple Flutter mobile application developed for DES3113 Mobile Application Development Lab Test. This app allows users to register, login, logout, and manage their personal task list using Firebase Authentication and Cloud Firestore.

## Features

* User registration using email and password
* User login using email and password
* User logout function
* Add new task
* Display task list from Firestore
* Edit existing task
* Delete existing task
* Filter task by due date
* Each user can only view and manage their own tasks

## Technologies Used

* Flutter
* Dart
* Firebase Authentication
* Cloud Firestore
* Firebase CLI / FlutterFire CLI
* GitHub

## Firestore Database Structure

```text
users
 └── userId
      └── tasks
           └── taskId
                ├── title
                ├── description
                ├── dueDate
                └── createdAt
```

## Application Flow

```text
Start App
 → Login or Register
 → Task List Page
 → Add Task / Edit Task / Delete Task
 → Logout
```

## Screenshots

Login Screen

<img src="screenshots/login.png" alt="Login Screen" width="250"/>

Task List Screen

<img src="screenshots/mytask.png" alt="Task List Screen" width="250"/>

## How to Run This Project

1. Clone this repository:

```bash
git clone https://github.com/your-username/des3113-firebase-task-manager.git
```

2. Open the project folder:

```bash
cd my-task-manager
```

3. Install dependencies:

```bash
flutter pub get
```

4. Run the app:

```bash
flutter run
```

For Chrome:

```bash
flutter run -d chrome
```

## Firebase Setup

This project uses Firebase Authentication and Cloud Firestore. To run the project with your own Firebase account:

1. Create a Firebase project in Firebase Console.
2. Enable Email/Password sign-in method in Firebase Authentication.
3. Create Cloud Firestore database.
4. Configure Firebase with FlutterFire CLI:

```bash
flutterfire configure
```

5. Make sure `firebase_options.dart` is generated inside the `lib` folder.

## Author

Name: Nurul Syakirah binti Sobberi
Course: DES3113 Mobile Application Development
Project: My Task Manager
