# Flutter import notes

This is a source snapshot of the NeuraHome app from Google Drive. It has not been built or tested as part of the import.

- Generate your own local Firebase configuration (`lib/firebase_options.dart` and the applicable platform files). Do not commit credentials or signing keys.
- Supply the Firebase Realtime Database and NeuraBot service URLs through the Dart defines `NEURAHOME_FIREBASE_DATABASE_URL` and `NEURAHOME_NEURABOT_API_URL`. The original service addresses are not in this snapshot.
- Restore the Android Gradle wrapper JAR from a trusted Gradle installation before building Android. Local SDK paths, generated build outputs, and the original Git history are not included.
