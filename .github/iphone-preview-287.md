**iOS 26 or later. The IPA is unsigned and requires Apple signing before installation.** This is an arm64 device build. For a quick look, play the MP4 below.

- Both platforms display **Ludo**. The iPhone uses the Android icon artwork.
- The iPhone uses smaller base rings, seven counterclockwise dashes, lane-aligned groups and distance-based capture returns. The bundle ID remains unchanged.
- The [iPhone 17 simulator suite](https://github.com/ryuk7728/Ludo_King_Clone/actions/runs/53141703935) checks setup, movement, shared-square capture, persistence, computer play and results. The [gameplay recording](https://github.com/ryuk7728/Ludo_King_Clone/actions/runs/53141703881) uses staged positions with live game logic. Sound effects are synchronized from the app's playback events.

Verify the downloads with `shasum -a 256 -c SHA256SUMS`.

This is simulator footage with uneven frame delivery. Capture returns measured by the app clock were within 32 ms of five reference samples. Smoothness on physical hardware remains unverified.
