Weather Dashboard (Flutter)

A personalized weather dashboard app built for the IN3510 Wireless Communication & Mobile Networks assignment.

Features

Personalized Indexing: Derives coordinates automatically from Student Index (e.g., 224114G).

Live Weather: Fetches real-time data from the Open-Meteo API.

Offline Support: Caches the last successful weather data using shared_preferences for offline viewing.

Error Handling: Detects network connectivity using connectivity_plus and provides user-friendly error messages.

Tech Stack

Framework: Flutter (Dart)

API: Open-Meteo

State: setState (Native)

Persistence: shared_preferences

How to Run

Clone the repo.

Run flutter pub get.

Run flutter run.