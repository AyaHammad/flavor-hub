# Flavor Hub — Networking Advanced

A Flutter application demonstrating advanced networking concepts, authentication, local caching, pagination, and clean repository architecture.

## Overview

Flavor Hub is a recipe discovery application built with Flutter. It uses TheMealDB API to search for meals, browse recipes, view meal details, and explore categories and areas.

This project extends the original Flavor Hub application with advanced networking and data management features.

## Features

### 1. Networking with Dio
- Centralized API client configuration.
- Request and error handling through interceptors.
- Retry policy for eligible network failures.
- Request logging with API key redaction.
- Request cancellation for search operations.

### 2. JWT Authentication
- Login and logout handling.
- Secure access token and refresh token storage using Flutter Secure Storage.
- Automatic access token attachment to protected requests.
- Token refresh after eligible `401 Unauthorized` responses.
- Request retry after successful token refresh.
- Queued interceptor handling for concurrent requests during token refresh.

### 3. Local Caching with Hive
- Local storage using Hive CE.
- Cached meal search results.
- Cached meal details for offline fallback.
- Cache-then-network behavior for meal searches.
- Local data fallback when supported network requests fail.

### 4. Pagination and Infinite Scrolling
- Offset-based pagination using `limit` and `skip`.
- Cursor-based pagination using a cursor and page information.
- Automatic loading of additional items while scrolling.
- Loading indicators, error handling, retry actions, and refresh support.

### 5. Repository Pattern
- Separate remote and local data sources.
- Repositories coordinate data access.
- State management is separated from networking and persistence.

### 6. State Management and Navigation
- Provider and ChangeNotifier for state management.
- GoRouter for application navigation.
- Dedicated screens for discovering meals, browsing recipes, viewing meal details, settings, and pagination demonstrations.

## Tech Stack

- **Flutter & Dart**
- **Dio** — HTTP networking
- **Hive CE** — Local database and caching
- **Flutter Secure Storage** — Secure token storage
- **Provider** — State management
- **GoRouter** — Navigation
- **TheMealDB API** — Recipe data
- **DummyJSON API** — Authentication testing
- **RandomAPI.dev** — Cursor pagination demonstration

## Project Structure

```text
lib/
├── core/
│   ├── failure.dart
│   └── retry_policy.dart
├── data/
│   ├── local_meal_data_source.dart
│   ├── remote_meal_data_source.dart
│   └── cursor_remote_data_source.dart
├── interceptors/
│   ├── api_key_interceptor.dart
│   ├── auth_interceptor.dart
│   ├── logging_interceptor.dart
│   ├── refresh_token_interceptor.dart
│   └── retry_interceptor.dart
├── models/
├── router/
├── screens/
├── services/
├── state/
├── widgets/
└── main.dart

test/
├── auth_interceptor_test.dart
├── auth_service_test.dart
├── cursor_pagination_test.dart
├── discover_state_test.dart
├── local_meal_data_source_test.dart
├── meal_repository_test.dart
├── refresh_token_interceptor_test.dart
└── ...
```

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK compatible with the Flutter installation
- An IDE such as Visual Studio Code or Android Studio

### Installation

1. Clone or download the project.
2. Open a terminal in the project directory.
3. Install dependencies:

flutter pub get

4. ## Run the application:

flutter run

## Running Tests

## Run static analysis:

flutter analyze

## Run all tests:

flutter test


The project has been checked with both commands, and the test suite passed after adding a cursor pagination state test.

## Architecture

The application follows a layered architecture:

- **Remote Data Sources:** Fetch data from APIs using Dio.
- **Local Data Sources:** Read and write cached data using Hive.
- **Repositories:** Coordinate access to remote and local data.
- **State Classes:** Manage loading, success, empty, and error states.
- **Screens and Widgets:** Display application data and handle user interactions.

This separation improves maintainability, testability, and code organization.

## Notes

- Authentication and token refresh tests use