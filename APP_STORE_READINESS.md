# NutriTrack App Store Readiness

This repo's App Store target is the native SwiftUI app at `NutriTrack.xcodeproj`.
The old React/Vite/Capacitor web app has been removed from the repository.

## What the App Does

- Logs calories and macros by meal.
- Saves custom foods.
- Logs workouts manually.
- Reads Apple Health activity written by iPhone and Apple Watch:
  - steps
  - active energy
  - exercise minutes
- Writes logged weight to Apple Health when enabled.
- Imports the latest Apple Health weight from Settings.
- Stores app data locally with SwiftData.
- Native account login and cloud sync are still pending.

## Required Before App Store Upload

1. Join the Apple Developer Program.
2. Choose the final Bundle ID. Current native value:
   `com.nutritrack.NutriTrack`
3. In Xcode, set your Apple Team on the NutriTrack target.
4. Enable these capabilities for the App ID:
   - HealthKit
   - HealthKit Background Delivery
5. Confirm `NutriTrack.entitlements` is included in the target.
6. Archive the Release build in Xcode and upload to App Store Connect.

## Required App Store Connect Metadata

1. App name: `NutriTrack`
2. Category: Health & Fitness
3. Age rating: answer truthfully; no medical diagnosis is provided.
4. Privacy Policy URL: required.
5. Support URL: required.
6. Screenshots for the iPhone sizes Apple requests.
7. Review notes:
   - Explain that Apple Watch data syncs through Apple Health.
   - Explain requested Health permissions.
   - If native account sync is added before submission, include test credentials.

## Privacy Policy Must Say

Use a hosted privacy policy before submission. It should say:

- Nutrition logs, custom foods, workouts, weight, and profile settings are stored
  locally on the user's device.
- Apple Health data is read only after the user grants permission.
- The app reads steps, active energy, exercise minutes, workouts, and body mass.
- The app can write body mass when the user logs weight and the setting is on.
- Health data is not sold, used for advertising, or shared with third parties.
- The app is for personal tracking and is not medical advice.

## HealthKit Testing Checklist

1. Install the app on your iPhone from Xcode or TestFlight.
2. Pair and wear your Apple Watch.
3. Open the app and grant Apple Health permissions.
4. Walk for several minutes and wait for Apple Watch to write Health data.
5. Reopen NutriTrack and verify steps, active energy, and exercise minutes update.
6. Log weight and verify it appears in Apple Health.
7. Turn off Health permission in iOS Settings and verify the app shows a clear warning.

## Known Release Risks

- App Store review can reject apps that are only web wrappers. Ship the SwiftUI app.
- If account login/cloud sync is added, Apple requires in-app account deletion.
- Do not make medical claims in screenshots, description, or marketing copy.
- HealthKit access must only be used for the user's personal tracking experience.
