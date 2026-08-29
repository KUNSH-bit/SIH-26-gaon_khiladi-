# GaonKhiladi

GaonKhiladi is a Flutter-based sports development and athlete performance tracking application designed to help athletes and coaches track performance, discover opportunities, monitor competitions, and compare progress against relevant benchmarks.

## Overview

GaonKhiladi provides separate experiences for athletes and coaches.

Athletes can:

* Create and manage their athlete profile
* Select their sports during onboarding
* Select positions for supported team sports
* Record and track performance metrics
* View performance trends through graphs
* Compare performance against benchmarks
* View relevant competitions and trials
* Register for tournaments
* Track registered tournaments in upcoming competitions
* View sports-related news

Coaches can:

* View competitions and trials relevant to their athletes
* Track upcoming tournaments
* View athletes under their supervision
* Select individual athletes and view their performance information
* Monitor athlete progress

## Key Features

### Athlete Performance Tracking

Athletes can record different performance metrics and view their progress over time. Performance records include the metric name, recorded value, target value, calculated progress, and synchronization status.

### Sport-Specific Experience

The sports selected during onboarding are used throughout the athlete experience. This prevents unrelated sports and performance metrics from being displayed.

Supported sports include:

* Athletics
* Kabaddi
* Taekwondo
* Football
* Badminton
* Cricket

Team sports can also collect an athlete's playing position.

Examples include:

Football:

* Goalkeeper
* Defender
* Midfielder
* Attacker

Cricket:

* Batsman
* Bowler
* All-rounder
* Wicketkeeper

Kabaddi:

* Raider
* Defender
* All-rounder

### Performance Visualization

Performance data is displayed using charts so athletes and coaches can understand changes over time.

Performance graphs use actual dates rather than generic entry labels, making the progression easier to interpret.

### Benchmark Indicator

Performance relative to benchmarks is represented using a simple status indicator:

* Red: Below Average
* Yellow: Around Average
* Green: Top 5 / National Standard

### Leaderboards

The leaderboard can be filtered according to:

* Sport
* District
* State

This allows athletes to view comparisons relevant to their selected sport and geographical scope.

### Competitions and Tournaments

Athletes can view available competitions and trials for their selected sports.

When an athlete registers for a tournament, it is immediately added to their Upcoming Tournaments section.

Coaches can also track competitions involving their athletes and view important upcoming tournament information.

### Offline-First Data Storage

The application uses SQLite for local persistent storage. This allows core performance information to remain available without requiring a constant internet connection.

Performance records include a synchronization status so locally stored records can be identified for future synchronization.

SharedPreferences is used for lightweight persistent application information such as onboarding and selected athlete information.

## Technology Stack

* Flutter
* Dart
* SQLite
* SharedPreferences
* FL Chart

## Application Architecture

The application follows a Flutter-based structure where the user interface communicates with application logic and the local database layer.

```text
Flutter UI
    |
    v
Dart Application Logic
    |
    v
Database Helper
    |
    v
SQLite
```

Performance data can then flow back through the application logic and be displayed in charts, leaderboards, profiles, and other relevant screens.

## Database

The application uses SQLite for structured local data storage.

Performance records contain fields such as:

```text
id
metric_name
metric_value
target_value
progress
is_synced
```

The `is_synced` field supports the application's offline-first design by identifying records that have not yet been synchronized.

## Project Structure

The main application logic is currently contained within the Flutter project, with the primary application entry point located at:

```text
lib/
└── main.dart
```

The Android application configuration is located under:

```text
android/
```

## Getting Started

### Prerequisites

Install:

* Flutter SDK
* Android Studio or another supported Android development environment
* Android SDK
* A physical Android device or Android emulator

### Installation

Clone the repository:

```bash
git clone <repository-url>
```

Navigate into the project:

```bash
cd <project-folder>
```

Install Flutter dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

## Current Status

GaonKhiladi is currently a functional prototype demonstrating the core athlete and coach workflows, local data storage, performance tracking, competition registration, leaderboards, and performance visualization.

Some components of a production-scale system, such as a secure remote backend, verified competition and performance data, centralized authentication, and a production AI/ML model, would require further implementation.

## Future Development

Potential future improvements include:

* Secure cloud-based backend
* User authentication and role-based access
* Cloud synchronization
* Verified athlete performance records
* Official competition and ranking data integration
* Advanced athlete analytics
* AI-assisted performance analysis
* Athlete recommendations for coaches
* Expanded sport and position support
* Improved data security and privacy

## Purpose

GaonKhiladi aims to provide a centralized digital platform for athlete development, performance tracking, competition discovery, and coach-athlete management, with an emphasis on accessibility and functionality in environments where reliable internet connectivity may not always be available.

## License

This project is currently developed as a prototype. Licensing information can be added when the project's distribution terms are finalized.

## Author

KUNSH-bit
