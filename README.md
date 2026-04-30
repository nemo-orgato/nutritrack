# NutriTrack

NutriTrack is now a native iOS SwiftUI app. The old React/Vite/Capacitor web app
has been removed from this repository.

## App Target

- Xcode project: `NutriTrack.xcodeproj`
- Scheme: `NutriTrack`
- Current Bundle ID: `com.nutritrack.NutriTrack`
- Storage: SwiftData on device
- Health integration: HealthKit

## Current Features

- Log meals and macro totals.
- Save custom foods.
- Track daily weight.
- Read Apple Health activity from iPhone and Apple Watch:
  - steps
  - active energy
  - exercise minutes
- Write logged weight to Apple Health when enabled.
- Import latest Apple Health weight from Settings.

## Local Build

Open the project in Xcode:

```bash
open NutriTrack.xcodeproj
```

Command-line Release build without code signing:

```bash
xcodebuild -project NutriTrack.xcodeproj \
  -scheme NutriTrack \
  -configuration Release \
  -destination generic/platform=iOS \
  CODE_SIGNING_ALLOWED=NO \
  build
```

For App Store/TestFlight, configure your Apple Developer Team in Xcode, enable
HealthKit capabilities for the App ID, archive, and upload through Organizer.

## Backend

The `supabase/` folder is kept for the upcoming native account and cloud-sync
work. It is not web app code.
