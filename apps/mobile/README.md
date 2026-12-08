# ZanNext Mobile Client

Flutter / Dart client for the ZanNext marketplace.

## Backend integration

The application communicates with the separate FastAPI service through `lib/services/api_client.dart`. The current local API base URL is `http://localhost:8000`.

The API service is maintained in the sibling workspace directory `../../services/api` (outside this Git repository). Its PostgreSQL database is accessed by the API, not directly by the Flutter client.

## Development

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d web-server --web-port 8080
```

## Migration note

This codebase originated from a Firebase/Firestore implementation. Legacy compatibility models, stubs, and Firebase-related configuration may still exist. Consult the workspace-level `docs/architecture.md` and `docs/database.md` before removing migration-era code or configuration.
