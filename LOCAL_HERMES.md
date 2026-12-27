# Local Hermes mode

Local Hermes turns Noa into a simple phone chat client for the Hermes Agent on `nuc-1`. It talks to `hermes-halo-bridge` over Tailscale (`wss://`). It does not use Brilliant Labs' Django API, JWT login, or LiveKit.

## What you need

1. Tailscale on the phone, joined to the same tailnet as `nuc-1`.
2. The bridge running on `nuc-1` (`wss://nuc-1.tail04f2b7.ts.net/ws`).
3. The bridge token from `/home/laird/.config/hermes-halo/bridge-token` on `nuc-1`.

The health check `GET https://nuc-1.tail04f2b7.ts.net/healthz` returns `ok` and does not need the token.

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

## Switch back to full Noa

Turn Local Hermes off in the chat settings, then restart the app if this process started in Local Hermes (that launch skips Firebase on purpose).
