# Mizanaa

Mizanaa is a personal expense tracker built with Flutter.

## Project Structure

- `lib/screens/`: app screens, grouped by feature (`auth`, `transactions`, `analysis`, `calendar`, and `settings`).
- `lib/models/`: data models used by screens and services.
- `lib/widgets/`: reusable UI components.
- `lib/data/local/`: SQLite and local preferences.
- `lib/data/sync/`: cloud synchronization.
- `lib/services/`: authentication, notifications, location, exchange rates, and recurring transactions.
- `lib/state/`: app state providers.
- `lib/utils/`: shared constants, date helpers, and small utilities.
- `lib/config/`: Firebase and external-service configuration.
- `lib/localization/`: translations and localization helpers.

Start the app with:

```bash
flutter run --dart-define-from-file=env.json
```
