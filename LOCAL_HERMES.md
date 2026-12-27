# Local Hermes mode

Local Hermes turns Noa into a simple phone chat client for the Hermes Agent on `nuc-1`. It talks to `hermes-halo-bridge` over Tailscale (`wss://`). It does not use Brilliant Labs' Django API, JWT login, or LiveKit.

When Halo glasses are paired, Local Hermes also relays Hermes replies to the round 256×256 Halo display.

## What you need

1. Tailscale on the phone, joined to the same tailnet as `nuc-1`.
2. The bridge running on `nuc-1` (`wss://nuc-1.tail04f2b7.ts.net/ws`).
3. The bridge token from `/home/laird/.config/hermes-halo/bridge-token` on `nuc-1`.
4. Optional: Brilliant Labs Halo glasses, awake and in pairing mode.

The health check `GET https://nuc-1.tail04f2b7.ts.net/healthz` returns `ok` and does not need the token.

## iPhone build and install (Xcode)

1. Install Xcode, [fvm](https://fvm.app), and the repo toolchain from the [README](README.md).
2. Copy `.env.template` to `.env` if needed. Keep `LOCAL_HERMES=true` if you want this mode on launch.
3. From the repo root:

```sh
fvm flutter pub get
cd ios && ./fix_package_swift.sh && cd ..
fvm flutter run --release --dart-define=LOCAL_HERMES=true
```

To install on a specific iPhone:

```sh
fvm flutter devices
fvm flutter run --release -d <device-id> \
  --dart-define=LOCAL_HERMES=true \
  --dart-define=HERMES_WS_URL=wss://nuc-1.tail04f2b7.ts.net/ws \
  --dart-define=HERMES_BRIDGE_TOKEN="$(ssh nuc-1 cat /home/laird/.config/hermes-halo/bridge-token)"
```

Or open `ios/Runner.xcworkspace` in Xcode, select your team and the iPhone, then Run. Pass the same dart-defines in the scheme if you launch from Xcode.

The phone needs Tailscale connected so `nuc-1.tail04f2b7.ts.net` resolves. Bluetooth permission is requested the first time you tap the Halo pill.

## Launch Local Hermes by default

Public flags only. Never put the token in `.env` (that file is bundled into the app).

In `.env`:

```env
LOCAL_HERMES=true
HERMES_WS_URL=wss://nuc-1.tail04f2b7.ts.net/ws
```

Or pass dart-defines:

```sh
fvm flutter run \
  --dart-define=LOCAL_HERMES=true \
  --dart-define=HERMES_WS_URL=wss://nuc-1.tail04f2b7.ts.net/ws \
  --dart-define=HERMES_BRIDGE_TOKEN="$(ssh nuc-1 cat /home/laird/.config/hermes-halo/bridge-token)"
```

`HERMES_BRIDGE_TOKEN` is optional. If it is omitted, paste the token once in Local Hermes settings; it is stored in the phone Keychain / Keystore.

With `LOCAL_HERMES=true`, the app opens the Hermes chat on launch and skips Brilliant Labs login, Firebase, and LiveKit.

## Open Local Hermes from the full Noa app

- On the login screen, tap **Talk to local Hermes**.
- In Settings, tap **Local Hermes** to open the chat, or **Use Local Hermes on launch** to make it the default.

## In the chat

- The status chip shows Connected, Reconnecting, Auth error, or Offline.
- History loads the latest 10 messages; **Load older messages** asks for the previous page.
- Replies are not streamed. Tool calls can take minutes; the app keeps the socket alive with `ping` and shows **thinking / running tools...** until the full reply arrives.
- Settings: WebSocket URL, token, **Test connection** (`/healthz`).

If the handshake returns HTTP 401, the status is **Auth error**. Check the token.

## Halo glasses in Local Hermes mode

Local Hermes reuses Noa's Halo BLE stack (`brilliant_ble` / `brilliant_msg`, script upload, HUD layout) without Brilliant Labs login.

1. Wake Halo. For a new pair, hold the temple button until the second chime (about 5 seconds) so the light blinks faster.
2. Tap the **Halo** pill in the chat top bar (or in Local Hermes settings).
3. Allow Bluetooth if iOS asks, then tap the glasses in the scan sheet.
4. The pill shows **Searching**, **Connecting**, then **Connected** and battery percent when Halo reports it.
5. Tap the pill again to disconnect.

## Swarm / Hermes / Managers views

On WebSocket connect the app sends `halo_view_set` with `view: swarm` and `subscribe: true`. The bridge then pushes `halo_image` PNGs (256×256) and `halo_view` updates.

The chat shows **Swarm / Hermes / Managers** pills:

- Swarm badge: `summary.attention + summary.decisions`
- Hermes badge: `hermes.unread`
- Managers badge: `summary.attention`

Tap the circular preview to cycle `swarm → hermes → managers`. **Refresh** asks for a new swarm or managers graphic. While the app is in the foreground and the view is Swarm or Managers, the phone also sends `swarm_status_request` about every 15 seconds.

When Halo is connected, swarm and managers PNGs go to the glasses through the existing `TxSprite` / image-sprite pipeline. If a transfer is already running, newer frames replace the queued one so BLE does not back up. Switching to Hermes (or showing thinking / a reply) clears the image sprite first, then draws the circular text page.

### Temple button

- **Single press:** on Hermes with more than one text page, advance the page; otherwise cycle Swarm → Hermes → Managers.
- **Double press:** jump to Hermes, or back to Swarm if already on Hermes.
- **Long press:** refresh the swarm or managers graphic.

When a Hermes reply arrives and Halo is connected, the phone paginates the text with `CircularTextLayout` / `TxTextPage` so lines stay inside the round 256×256 glass, then sends each page through the existing Halo text HUD (`PlainTextView`, 182×120 body). Phone previous / next controls still work for text pages.

While Hermes is running tools, the glasses show `thinking...`.

## Voice input

On-device speech-to-text and Halo mic capture in this app go through TheStage's `qlip_sdk` and the LiveKit / Noa voice session. Those paths need the native SDK (not in this repository) and, for cloud voice, Brilliant Labs login. Local Hermes therefore stays text-first. Halo BLE display and paging do not depend on that voice stack.

TODO: add a phone mic hook that turns speech into `user_text` once a LiveKit-free STT path is available on device.

## Switch back to full Noa

Turn Local Hermes off in the chat settings, then restart the app if this process started in Local Hermes (that launch skips Firebase on purpose).
