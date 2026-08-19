# BreakdownMap — App

The phone app people use to report road problems — potholes, debris, a
broken-down vehicle, flooding, a rough shoulder — and get warned about them
ahead of time while driving.

Part of a 3-piece project. This app is what citizens use; the other two
pieces are what the municipality uses to see and fix what gets reported.

| Piece | Repo | What it is |
| --- | --- | --- |
| **App** (this one) | you are here | Flutter phone app |
| [Backend](https://github.com/KritMukul/BreakdownMap_Backend) | `BreakdownMap_Backend` | The server all three talk to |
| [Dashboard](https://github.com/KritMukul/BreakdownMap_Dashboard) | `BreakdownMap_Dashboard` | The screen a municipality uses |

Built with **Flutter and Riverpod**. Talks to the backend over plain HTTP and
one WebSocket for live updates.

---

## How to run it

```bash
cp dart_define.example.json dart_define.json   # one-time, fill in your values
flutter pub get
flutter run --dart-define-from-file=dart_define.json
```

`flutter run` with no flags also works — every setting has a checked-in
default, so the flag is only needed to point the app at a different backend
or use a different Google Maps key.

The Google Maps key also needs to reach the native Android side, which the
flag above cannot do on its own:

```bash
cp secrets.properties.example secrets.properties   # one-time, fill in your key
```

See `CLAUDE.md` for exactly why there are two files for one key.

---

## The files

| Folder | What's in it |
| --- | --- |
| `lib/core/` | Settings ([app_config.dart](lib/core/config/app_config.dart)) and the app's colours and theme. |
| `lib/data/models/` | The shapes of the data the server sends — a hazard report, a live update. |
| `lib/data/services/` | Talking to the outside world: the server, the phone's GPS, Google Sign-In. |
| `lib/providers/` | Riverpod state — the one place each piece of app state lives. |
| `lib/ui/screens/` | The full-page screens: map, login, profile. |
| `lib/ui/widgets/` | Smaller reusable pieces: the report sheet, the approach-alert banner. |

---

## How it works

**Reporting a hazard.** Tap a hazard type, and a pin appears on the map
immediately — before the server has even replied. If the request succeeds,
the temporary pin is swapped for the real one. If it fails, the pin is
removed. This is what makes reporting feel instant instead of laggy.

**Live updates.** The app keeps one WebSocket connection open to the server.
The moment anybody reports or confirms a hazard nearby, it appears on your
map without you refreshing. If the connection drops, the app waits a couple
of seconds and reconnects, waiting longer each time it fails again.

**Approach alerts.** While driving, the app checks every couple of seconds
whether a hazard is coming up ahead of you — close enough, and roughly in
the direction you're heading — and shows a warning banner. Each hazard only
warns you once, so it doesn't nag if you're stuck near it in traffic.

**Confirming a hazard.** Reporting the same hazard somebody already reported,
close to the same spot and recently, doesn't create a second pin — it adds a
confirmation to the existing one instead, which is also what tells the
backend a place is becoming a real problem worth sending to the municipality.

**Points.** Reporting something new earns more points than confirming an
existing one. Your rank and point count are on the profile screen, and they
refresh automatically right after you report.

---

## Settings

Two files hold values you fill in yourself, both gitignored so your own keys
never get committed:

- **`dart_define.json`** — the backend address and the Google Maps key, read
  by the Dart code.
- **`secrets.properties`** — the same Maps key again, but for the native
  Android manifest, which the Dart-side file above cannot reach.

Both have a `.example` file checked in as a template.
