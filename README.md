# audioshare-more

One-command wrapper around [Audio Share](https://github.com/mkckr0/audio-share) (`as-cmd`) that automates the phone side over ADB over USB tethering.

## What it does

1. Detects your active USB tethering interface and IP.
2. Wakes your phone and unlocks it with your PIN from `.env` (if locked).
3. Opens Audio Share, types in the detected USB IP, and hits Play.
4. Swipes the app away from Recents (so the background audio service keeps running) and turns the screen off.
5. Starts `as-cmd` bound to the USB interface.

## Setup

1. Install `adb` on your Linux machine and enable **USB Debugging** on your phone.
2. Install the [Audio Share](https://github.com/mkckr0/audio-share) app on your phone.
3. Copy `.env.example` to `.env` and add your phone PIN:
   ```bash
   cp .env.example .env
   ```
4. Plug in your phone, turn on **USB Tethering**, and run:
   ```bash
   ./start.sh
   ```

> **Note:** The tap/swipe coordinates in `start.sh` are tuned for a `1080x2400` screen. If your phone has a different resolution, adjust `HOST_X`, `HOST_Y`, `PLAY_X`, `PLAY_Y`, and the Recents swipe coordinates in `start.sh`.

## Screenshots

| Full Flow (16fps) | Host IP Entered | Streaming Active |
| :---: | :---: | :---: |
| ![Full ADB flow](screenshots/demo.gif) | ![Host IP set](screenshots/1-host-ip.png) | ![Streaming active](screenshots/2-playing.png) |

## Credits & License

- `as-cmd` and the Android app are from [mkckr0/audio-share](https://github.com/mkckr0/audio-share) (licensed under [Apache License 2.0](LICENSE)).

---

i just wanted to plug my phone in, run one command, and have audio playing without unlocking my phone, opening the app, squinting at an IP address, typing it in, hitting play, swiping the app away, and locking the screen every single time.

so yeah, now a bash script does all of that while my phone stays face-down on the desk. lazy? maybe. works? every time.
