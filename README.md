# Moto Part admin

Standalone Flutter web administration for Moto Part v2, using the PRD and admin implementation prompt at the workspace root. No Firebase dependency or initialization is included. Original Flutter/mobile/backend source has not been modified.

## Run

```sh
cd /Users/mriyas/Projects/Motopart/v3/admin-app
/Users/mriyas/dev-sdk/flutter/bin/flutter pub get
/Users/mriyas/dev-sdk/flutter/bin/flutter run -d chrome --web-port 5173
```

The app starts at sign in. **Open local preview** explicitly enters an in-memory sample workspace; it is not authentication. Preview changes survive navigation but reset on page reload. Preview is available by default in debug builds; release builds hide it unless explicitly built with `--dart-define=ENABLE_PREVIEW=true`. No default credentials exist. Normal sign in always calls the backend.

To use a running backend:

```sh
/Users/mriyas/dev-sdk/flutter/bin/flutter run -d chrome --web-port 5173 \
  --dart-define=API_BASE_URL=http://localhost:8080/api/v1/admin
```

Default `API_BASE_URL` is `/api/v1/admin`, resolved on the current origin. For production, serve Flutter and proxy this path to Spring Boot on the same origin. Browser requests include cookies; the browser controls HttpOnly session cookies. Never put AWS credentials, passwords, shared admin tokens or private keys in dart defines or app assets.

## Included

- Backend session restoration, login/logout, CSRF token exchange and password change; session expiry redirects to login and preserves a safe local destination.
- Responsive sidebar/drawer and English/Arabic UI with RTL layout.
- Dashboard with counts, recent posts and recent activity from the API.
- All seven catalog add forms support 1–20 entries with shared parent selections, per-row validation, removable rows and a scrollable form. Creates use individual API calls; after a partial failure only unsaved rows are retried. Editing remains one record at a time.
- All seven catalog levels, bilingual create/edit forms, dependent parent selection, search, pagination, activation/deactivation and optimistic concurrency versions.
- Advertisement image selection/upload, preview, English/Arabic copy, URL validation, ordering, edit, activation and confirmed soft deletion.
- Post search and status, buy/sell, vehicle type, city and date filters; details, image gallery with pinch/zoom, and reasoned moderation with version checks.
- Auto approval settings saved only after server confirmation.
- Explicit disposable preview implementation, API tests and desktop/mobile widget tests.

## Backend integration status

This folder implements the requested **Flutter admin client**. It does not implement or deploy the Java backend. The older backend inspected in `Source Code/Back-End/motopart-backend` does **not** currently supply the v2 endpoints this app needs. Its Firebase admin credential scheme and shared-token routes are intentionally not used as a login fallback.

A separately developed backend is currently located at `/Users/mriyas/Projects/Motopart/v3/v3/backend`; its API documentation can guide integration. It was not started or end-to-end tested in this frontend task.

Implement or verify [the API contract](docs/openapi.json) and [backend integration requirements](docs/backend-integration.md) before using live data. Real sign in, permissions, persistence, moderation visibility enforcement, audit records and S3 storage cannot be verified until that server exists. The local preview is labelled throughout and never silently replaces a failed network call.

## Build and check

```sh
/Users/mriyas/dev-sdk/flutter/bin/flutter analyze
/Users/mriyas/dev-sdk/flutter/bin/flutter test
/Users/mriyas/dev-sdk/flutter/bin/flutter build web --release
```

Release output: `build/web`. Routes use URL hashes so static hosts do not need path rewrites. Login/session verification is server-based, so refreshing a live session restores it through `/auth/me`. Refreshing preview returns to sign in by design. Pending form edits are not persisted.

For a build served under a subdirectory, also set `flutter build web --base-href /your-path/` and use an appropriate API base URL. Package resolution is captured in `pubspec.lock`; the SDK used is the one at the user-provided path.

Verification results: [docs/VERIFICATION.md](docs/VERIFICATION.md).
