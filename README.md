# Channel Stream (Flutter)

A lightweight companion app that mirrors a **specific YouTube channel**.  
It fetches the latest uploads and live status directly from the YouTube Data API, shows “Live” and “New (≤24h)” badges, and provides a clean, dark UI with quick actions.

## Features
- Live detection with animated indicator  
- “New” badge for videos published in the last 24 hours  
- Filter bar: All • Live • New • Videos  
- Pull-to-refresh & smooth scrolling feedback  
- High-quality thumbnails with overlay title  
- Bottom navigation to Discord, in-app channel page, and links screen  
- Native + animated custom splash for a seamless start  
- Runs on Android and Web (Chrome)

## Tech
- Flutter (Material 3, dark theme)
- Dio (HTTP)
- flutter_dotenv (env vars)
- url_launcher
- flutter_native_splash (native splash)
- flutter_launcher_icons (app icon)

## Getting Started
1. **Requirements**: Flutter SDK, a YouTube Data API key.
2. **Clone**: `git clone <your-repo-url>`
3. **Config**: create a `.env` in project root:
4. **Install deps**: `flutter pub get`
5. **Run**:
- Android: `flutter run`
- Web (Chrome): `flutter run -d chrome`

## Structure (excerpt)
lib/
main.dart
ui/
home_screen.dart
splash_screen.dart
components/
youtube_thumb.dart
status_badge.dart
services/
youtube_service.dart
models/
youtube_item.dart
assets/
icons/
app_icon_1024.png
splash_icon_432.png
...

## Env Notes
- `YT_API_KEY` must be enabled for the **YouTube Data API v3** in Google Cloud.
- `CHANNEL_ID` is the target channel (not the @handle).

## License
MIT — feel free to use and adapt.
