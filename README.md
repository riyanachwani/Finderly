# Finderly

A Flutter app for discovering nearby places such as restaurants, cafes and turfs based on the user's location.

> **Status: early development.** The repository currently contains the app skeleton (navigation, theming and Firebase build setup). The screens are placeholders and the location search features below are planned, not implemented yet.

## Planned features

- Location-based discovery of nearby restaurants, cafes, turfs and other places
- User authentication with Firebase (sign up, login, forgot password)
- Map view of results
- Filters by type and distance, and manual location entry
- User profile

## What is implemented

- App entry point with named routes for Landing, Signup, Login, Forgot Password and Dashboard (each currently a placeholder screen)
- Light and dark `ThemeData` using the AR One Sans font from Google Fonts, exposed through a `provider` `ThemeModel`
- Android Gradle configured with the Google Services plugin for Firebase
- Image and font assets for the upcoming UI (`assets/`)

## Tech stack

- Flutter, Dart SDK `>=3.3.0 <4.0.0`
- `provider` ^6.1.2, `google_fonts` ^6.2.0, `shared_preferences` ^2.2.3
- Firebase (Android Google Services plugin 4.3.15)

## Project structure

```
lib/
├── main.dart                 # App entry, ThemeModel, routes
├── landing.dart              # Landing screen (placeholder)
├── auth/                     # Login, signup, forgot password (placeholders)
├── dashboard/dashboard.dart  # Dashboard (placeholder)
├── utils/routes.dart         # Route names
└── widgets/themes.dart       # Light and dark themes
```

## Getting started

### Prerequisites

- Flutter SDK (Dart 3.3 or newer)
- A Firebase project with an Android app registered

### Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/riyanachwani/Finderly.git
   cd Finderly
   ```
2. Add your Firebase config file at `android/app/google-services.json` (it is git-ignored). The Android build applies the Google Services plugin and will fail without it.
3. Install dependencies and run:
   ```bash
   flutter pub get
   flutter run
   ```

## Author

**Riya Nachwani** - [github.com/riyanachwani](https://github.com/riyanachwani)
