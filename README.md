💰 MoneyTarget – Money Target Tracker

A modern Flutter application to track income, manage savings targets, and visualize financial progress across Monthly, Weekly, and Yearly periods.
Built with Material 3, persistent local storage, and a clean UI/UX.

📱 App Overview

MoneyTarget helps users:
Define savings or income targets
Track collected income
Monitor progress visually
View income history
Choose preferred currency
Switch between light & dark mode
Persist data locally (offline-first)

✨ Features
🎯 Target Management

Supports Monthly, Weekly, and Yearly targets
Fully editable from Settings
Persisted using SharedPreferences

💵 Income Tracking

Add income per period
Auto-updates progress & remaining balance
Each entry includes:

Amount
Currency
Timestamp
Period

📊 Visual Progress

Circular progress indicator
Percentage completion
Collected vs remaining breakdown

🕒 Income History

Filtered by selected period
Sorted by most recent
Human-readable timestamps

💱 Currency Support

Global currency picker
Flag, symbol, and currency code support

🌙 Theme Support

Light & Dark modes
Automatically saved and restored

🔐 Local Persistence
All data stored locally
No internet connection required

🧱 Architecture

Flutter Stateful Widgets
Local state management using setState
Offline-first with SharedPreferences
Simple, clean, and scalable structure

📂 Project Structure
lib/
├── main.dart
├── home_screen.dart        # Dashboard
├── settings_screen.dart    # Settings & Preferences
├── models/
│   └── income_entry.dart   # Income model

🚀 Getting Started
Prerequisites
Flutter SDK ≥ 3.0
Dart ≥ 2.18
Android Studio / VS Code

Installation
git clone https://github.com/your-username/moneytarget.git
cd moneytarget
flutter pub get
flutter run

📦 Dependencies
Package	Purpose
flutter/material.dart	UI framework
shared_preferences	Local data storage
intl	Currency & date formatting
currency_picker	Currency selection
🧾 Data Persistence

Stored using SharedPreferences:

Key	Description
isDarkMode	Theme preference
currency	Selected currency
totalTargets	Targets per period
collected	Collected amounts
history	Income entries
📊 Income Model
class IncomeEntry {
final double amount;
final String currency;
final DateTime timestamp;
final String period;
}


Serialized to JSON for storage.

⚙️ Core Screens
🏠 Dashboard

Progress indicator
Period selector
Target & collected stats
Income history
Add income bottom sheet

➕ Add Income Sheet
Amount input
Period selection
Preset values
Keyboard-safe animations
⚙️ Settings

Currency picker
Target editor
Dark mode toggle
Glassmorphism UI

🎨 UI & Design

Material 3
Gradient headers
Animated transitions
Glassmorphism cards
Responsive layouts

🧪 Platform Support

✅ Android
✅ iOS
✅ Web (minor adjustments)

⚠️ Current Limitations

No cloud sync
No authentication
No advanced charts
Single-device storage only

🔮 Future Improvements

Firebase / cloud sync
Charts (bar, line)
Category-based income
Notifications on target completion
Export to CSV / PDF
Riverpod or Bloc state management
