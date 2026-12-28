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

## Spatial navigation

On WebSocket connect the app sends `halo_nav` at level 1 (`worker: 0`, `pinned: false`, slot omitted so the server picks the default) and subscribes to live `halo_image` frames.

| Level | What you see |
| --- | --- |
| 0 | Ambient: black screen and top attention arcs |
| 1 | Left-to-right carousel of `hermes` and live swarms |
| 2 | Hermes chat HUD, or that swarm's manager and workers |
| 3 | Live agent terminal for the selected manager or worker |

The circular preview shows the 256×256 PNG, or the Hermes text HUD when `spatial.hermes_hud` is true. Under it: Look Up (`▲`), Look Down (`▼`), Left, Right, Pin, and the breadcrumb.

- Single tap on the preview drills deeper. Double tap goes back (blocked while pinned above level 0).
- Swipe left/right to move the carousel or turn pages. Swipe up/down to look up or down.

At level 3 on a swarm agent, the input says `Message <project> / <role>…` and sends `agent_input`. The `agent_input_result` status appears under the breadcrumb. Everywhere else the input says `Talk to Hermes…` and sends `user_text`, then jumps to the Hermes HUD.

When Halo is connected, non-empty PNGs go to the glasses through the existing `TxSprite` pipeline. Hermes HUD frames clear the sprite first. `MEDIA:` lines are stripped from circular Hermes text (`[media]` if the message was only media).

### Temple button

- **Single press:** move right (carousel or page).
- **Double press:** look up on L0–L2, or look down from L3 / Hermes.
- **Long press:** toggle Pin, or refresh when already at L0.

While Hermes is running tools, the glasses show `thinking...`.

## Voice input

On-device speech-to-text and Halo mic capture in this app go through TheStage's `qlip_sdk` and the LiveKit / Noa voice session. Those paths need the native SDK (not in this repository) and, for cloud voice, Brilliant Labs login. Local Hermes therefore stays text-first. Halo BLE display and paging do not depend on that voice stack.

TODO: add a phone mic hook that turns speech into `user_text` once a LiveKit-free STT path is available on device.

## Switch back to full Noa

Turn Local Hermes off in the chat settings, then restart the app if this process started in Local Hermes (that launch skips Firebase on purpose).
