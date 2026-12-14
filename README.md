# accomplivo

a native iOS app for goals, habits, vision boards and social accountability.

## Getting started

Requires Xcode 26 and XcodeGen. Run `brew install xcodegen`, then `xcodegen generate` and open Accomplivo.xcodeproj. Select an iOS 26 simulator and run.

## Run the tests

```bash
xcodegen generate
xcodebuild -project Accomplivo.xcodeproj -scheme Accomplivo -destination 'platform=iOS Simulator,name=<an iPhone simulator>' CODE_SIGNING_ALLOWED=NO test
```

Covers habit streak and date-boundary logic, reminder time validation, and an on-disk persistence round trip (habits, goals, vision items, partners) with no network. CI runs the same on every push.

## Install on your iPhone (free Apple ID / personal team)

1. Plug in the iPhone, unlock it, tap Trust, and enable Settings > Privacy & Security > Developer Mode.
2. Open Xcode > Settings > Accounts and sign in with your Apple ID. This creates a Personal Team.
3. Run `xcodegen generate`, then build and install (replace the team ID with yours from Xcode's Signing tab):

```bash
xcodebuild -project Accomplivo.xcodeproj -scheme Accomplivo -destination 'id=<DEVICE_UDID>' \
  -derivedDataPath build-device -allowProvisioningUpdates DEVELOPMENT_TEAM=<TEAM_ID> CODE_SIGN_STYLE=Automatic build
xcrun devicectl device install app --device <DEVICE_UDID> build-device/Build/Products/Debug-iphoneos/Accomplivo.app
```

Find the UDID with `xcrun devicectl list devices`. If the app won't open, trust your developer profile under Settings > General > VPN & Device Management.

Limits of a personal team: the install expires after 7 days (re-run the install), and push notifications (APNs) are unavailable. App Store release needs a paid Apple Developer Program account, a distribution profile, an app icon, a privacy policy, and App Store Connect metadata.

## Status

Working offline on device: habits with daily history, streaks and a 7-day chart; goals (full-page flow, photos, notes, dates); vision board (multiple photos, full-screen viewer, captions); local daily reminders; profile. Together is local-only.

Not done, needs server or credentials: Google sign-in client IDs, deploying the PHP API (MySQL, HTTPS), APNs delivery, online friends, cloud sync and shared challenges.
