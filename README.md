# Table Ludo for iPhone

Play offline with two to four seats, pass the phone, or assign seats to the computer. Classic supports **1 Token Out**. Quick starts two tokens on the track and ranks each player when their first token reaches home. In Team Up, opposite colors play together. Choose a color and token style at setup and continue a saved match after quitting the app. Open **Board layout** during a match to adjust the vertical position and side padding. The app saves those controls locally.

The project targets iOS 26 and the base iPhone 17. The SwiftUI app uses the match board, pins, dice frames, panels, and gameplay effects from the v8.0.0.280 Android preview. The Swift package owns rules, coordinates, layout math, and saved matches.

## Verify a build

Run the engine tests on a machine with Swift 6.2. On a Mac with Xcode 26 or later and the iPhone 17 simulator installed, build and run the app from `ios/LudoApp.xcodeproj` or run the commands below.

```sh
swift test --package-path ios/Packages/LudoCore
xcrun simctl list devices available
xcodebuild test -project ios/LudoApp.xcodeproj -scheme LudoApp \
  -destination "platform=iOS Simulator,id=$IPHONE_17_SIMULATOR_UDID" \
  -resultBundlePath ./iPhone17.xcresult ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO
```

Run the physical-device checklist from the plan on the candidate installed on the base iPhone 17. [iOS port plan](IOS_PORT_PLAN.md)

## TestFlight

Create the Apple Developer bundle identifier and App Store Connect app record before uploading. The proposed bundle ID is `com.ryuk7728.tableludo`. The signing team may choose a different registered ID.

The iOS workflow runs Swift tests and the iPhone 17 UI suite on macOS. A tag matching `ios-testflight-*` adds a TestFlight upload job after those tests pass. Configure the repository's `testflight` environment with the following values. Store the private key as an environment secret.

| Environment setting | Value |
| --- | --- |
| Variable `APPLE_TEAM_ID` | Apple Developer Team ID |
| Variable `APPLE_BUNDLE_ID` | Bundle ID for the App Store Connect record |
| Secret `APP_STORE_CONNECT_KEY_ID` | Key ID for an Apple team API key authorized to upload and provision the app |
| Secret `APP_STORE_CONNECT_ISSUER_ID` | App Store Connect issuer ID |
| Secret `APP_STORE_CONNECT_KEY_BASE64` | Base64-encoded contents of the API key's `.p8` file |

The app record, team access, and signing permissions must be valid for Xcode automatic provisioning. Apple processes the resulting upload. Add the processed build to a tester group and invite the intended recipient. A tester outside the App Store Connect team uses an external group, which can require Beta App Review. The invitation opens the build in the TestFlight app on the iPhone. [Apple TestFlight](https://developer.apple.com/testflight/)
