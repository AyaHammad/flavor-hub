# 🍽️ Flavor Hub — Advanced Networking

A Flutter recipe discovery application demonstrating advanced networking, authentication, local caching, pagination, and clean repository architecture.

## 📱 Screenshots

| Discover | Browse |
|---|---|
| ![Discover](screenshots/discover.jpeg) | ![Browse](screenshots/browse.jpeg) |

| Meal Details | Recipes |
|---|---|
| ![Meal Details](screenshots/meal_details.jpeg) | ![Recipes](screenshots/recipes.jpeg) |

| Countries & Areas | Settings |
|---|---|
| ![Countries](screenshots/countries.jpeg) | ![Settings](screenshots/settings.jpeg) |

## ✨ Features

### Networking with Dio
- Centralized API client configuration.
- Request and error handling through interceptors.
- Retry policies for eligible network failures.
- Request logging with API key redaction.
- Request cancellation for search operations.

### JWT Authentication
- Login and logout handling.
- Secure access and refresh token storage.
- Automatic access token attachment.
- Token refresh after eligible `401 Unauthorized` responses.
- Request retry after successful token refresh.
- Queued handling of concurrent requests during token refresh.

### Local Caching with Hive CE
- Cached meal search results.
- Cached meal details for offline fallback.
- Cache-then-network behavior.
- Local data fallback when supported network requests fail.

### Pagination
- Offset-based pagination using `limit` and `skip`.
- Cursor-based pagination.
- Infinite scrolling.
- Loading indicators, error handling, retry, and refresh support.

### Architecture & State Management
- Repository pattern with separate remote and local data sources.
- Provider and ChangeNotifier for state management.
- GoRouter for application navigation.
- Separation of networking, persistence, state, and UI layers.

## 🛠️ Tech Stack

- Flutter & Dart
- Dio — HTTP networking
- Hive CE — Local database and caching
- Flutter Secure Storage — Secure token storage
- Provider — State management
- GoRouter — Navigation
- TheMealDB API — Recipe data
- DummyJSON API — Authentication testing
- RandomAPI.dev — Cursor pagination demonstration

## 🏗️ Architecture

The application follows a layered architecture:

- **Remote Data Sources:** Fetch data from APIs using Dio.
- **Local Data Sources:** Read and write cached data using Hive.
- **Repositories:** Coordinate remote and local data access.
- **State Classes:** Manage loading, success, empty, and error states.
- **Screens and Widgets:** Display application data and handle user interactions.

This separation improves maintainability, testability, and code organization.

## 🚀 Getting Started

### Prerequisites
- Flutter SDK
- Dart SDK
- Visual Studio Code or Android Studio

### Installation

Clone the repository:

```bash
git clone https://github.com/AyaHammad/flavor-hub.git
```

Navigate to the project directory:

```bash
cd flavor-hub
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

## 🧪 Running Tests

Run static analysis:

```bash
flutter analyze
```

Run all tests:

```bash
flutter test
```

The project has been checked using static analysis and automated tests.

## 📌 Notes

- Authentication and token refresh tests use a testing API.
- The application integrates multiple APIs to demonstrate different networking and pagination approaches.
- Some features are included as advanced networking demonstrations.