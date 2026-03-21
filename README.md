# ecommerce-flutter

A Flutter e-commerce mobile app that consumes the backend API from `ecommerce-api-for-flutter`.

## About

This project is the Flutter client for the API repo below:
- `https://github.com/EmjayNerizon12/ecommerce-api-for-flutter`

## Features

- Product listing and details
- Categories and search
- Cart management
- Checkout flow
- User authentication (API-driven)

## Tech Stack

- Flutter (Dart)
- REST API backend (see linked API repo)

## Prerequisites

- Flutter SDK (stable)
- Dart SDK (bundled with Flutter)
- Android Studio / Xcode (for emulators or device builds)

## Setup

1. Clone this repository.
2. Install dependencies:

```bash
flutter pub get
```

3. Configure the API base URL in the Flutter app.

Look for the API base URL constant or config in the `lib/` folder and update it to match your API server. Example:

```text
http://localhost:3000
```

4. Run the app:

```bash
flutter run
```

## Running the API

Follow the API setup instructions in the backend repo:
- `https://github.com/EmjayNerizon12/ecommerce-api-for-flutter`

Make sure the API server is running before launching the Flutter app.

## Project Structure

- `lib/` Flutter source code
- `test/` Unit and widget tests
- `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/` platform builds

## Notes

- If you run on a physical device, use your machine's local network IP instead of `localhost` for the API base URL.
- Update CORS/allowed hosts in the API if required.

## License

MIT (or specify your license here)
