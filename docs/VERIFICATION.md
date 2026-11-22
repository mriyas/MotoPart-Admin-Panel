# Verification

Verified 9 November 2026 using the Flutter SDK at `/Users/mriyas/dev-sdk/flutter`. Final app location: `/Users/mriyas/Projects/Motopart/v3/admin-app`.

- `flutter analyze --no-pub`: no issues found.
- `flutter test --no-pub --timeout 45s`: 10 tests passed.
- `flutter build web --release --no-pub`: built `build/web`; WebAssembly compatibility dry run also succeeded. Production output hides the local preview unless `ENABLE_PREVIEW=true` is explicitly configured.
- Static scan of `lib`, `web`, `pubspec.yaml` and `pubspec.lock`: no Firebase, Firestore or Firebase service host references.
- Browser checks on the local Flutter web server: explicit preview entry, responsive drawer, dashboard, post filters, post detail navigation, return to intended route after preview entry, and Arabic label/RTL switching. Arabic detail screenshot saved in `screenshots/arabic-post-detail.png`.

The tests exercise CSRF fetch/rotation, credential request payloads, HTTP 401/403/409 failures, invalid HTML responses, preview moderation persistence/stale-write rejection, login validation, catalog creation, Arabic switching, narrow layouts, post approval with a reason, settings persistence and advertisement form validation.

No real administrator credentials were used. The separately developed backend was read for contract alignment but was not launched or modified by this frontend task. PostgreSQL persistence, deployed server authorization, real browser login/logout/password changes, real image/S3 uploads and production CORS/cookie configuration remain to be verified against a configured server. Preview uses disposable in-memory data and is never substituted for a failed live API call. Original mobile and legacy backend source and Firebase datasets remain untouched.

Catalog multi-row update: verified the 20-entry cap, scrollable fields with a visible scrollbar, row removal, duplicate validation, and partial-save retry without resending completed entries. All seven catalog levels use the same editor.
