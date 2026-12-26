# SKYBOUND — Floating Isles

A third-person 3D mobile adventure prototype built with Godot 4.8 and the Compatibility renderer.

## Current prototype
- Floating island hub, distant sky islands, stone bridges, stylized vegetation and luminous star crystals.
- Procedural atmosphere: gradient sky, warm directional light, fog and glow.
- Third-person player controller with acceleration, jump, sprint, aerial movement, and dash.
- Touch joystick, independent camera drag, two-finger pinch zoom, camera obstruction raycast.
- Collect five star crystals to awaken the portal.

## Controls
- Android: drag left side to move; drag upper-right area to orbit camera; pinch upper-right area to zoom.
- Buttons: Jump, Glide, Fly Up, Lower Altitude, Dash.
- Desktop: WASD, Space, Shift, right mouse drag.

## Build
GitHub Actions workflow: `.github/workflows/skybound-android.yml`.
The workflow exports `island_game/build/Skybound-debug.apk` as artifact `Skybound-Android-debug`.

## Honest status
This is an evolving prototype, not a finished open-world game. The avatar is currently a procedural mesh character with animated pivoted limbs; it is not yet an imported skinned humanoid rig. The island scenery is also procedural rather than a hand-authored environment asset pack. Touch input, collision and performance still require on-device validation.

## Credits
See [CREDITS.md](CREDITS.md). No third-party art/audio files are bundled at this stage.
