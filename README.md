# clave now

clave now shows, at a glance, what your Claude Code sessions are doing and what waits on you in
[clave](https://clave.one): on an iPhone held sideways, on a small USB bar screen on your desk, or both. A menu bar app on the
Mac runs it.

clave now is a [clave](https://clave.one) product. It is forked from [Tabby Pro](https://github.com/NaveenDA/tabby-pro) by
NaveenDA (MIT License, see `LICENSE`).

It answers one question: **what is Claude Code doing, and does anything need me?**

![The board on the bar screen: a session waiting for you, one working, one done (made-up data)](docs/bar-board.png)

![The clave view: what waits on you in clave, and the work in flight (made-up data)](docs/bar-clave.png)

- The **left** side is for the agent: the session in focus, its state, what it is doing right now, its last actions, and its cost and running time.
- The **right** side is for you: how many sessions wait on you, the context window, your 5 hour and 7 day usage, and every session with a coloured state.
- The **middle** is the live work map of tool calls, with a radar sweep that turns while a session is working. The map is drawn by [lot-map](https://github.com/alexeyw/lot-map)'s own code (MIT), served by clave now's work map server (`workmap/`).
- The **clave** view shows the approvals and questions that wait on you in clave, and the work you and your agents have open.

| Dot | Meaning |
| --- | --- |
| Amber, pulsing | Your turn: Claude asked a question and waits |
| Blue, pulsing | Working |
| Green | Done: the answer is ready, nothing is blocked |
| Red | The last action failed |
| Hollow blue ring | Ready: quiet for now |
| Grey | Idle for five minutes or more |

It switches by itself. A session waiting on you takes the screen, and so does a new clave request. Sessions that wait and sessions that work take turns every 6 seconds. With neither, it shows the most recently active session.

## Install the Mac app

You need macOS 13 or later, [Node](https://nodejs.org) 22 or later on your `PATH` (`brew install node`), and Claude Code.

1. Download `clave-now-<version>-macos.zip` from the [latest release](https://github.com/dotlabshq/clave-now/releases/latest).
   Its SHA-256 is in the `.sha256` file beside it: `shasum -a 256 ~/Downloads/clave-now-*-macos.zip` should print the same.
2. Unzip it (double-click in Finder) and move **clave now.app** to **Applications**.
3. The app is signed but not notarized by Apple, so macOS refuses to open a downloaded copy ("cannot be opened" or "is
   damaged"). Clear the download flag once, in Terminal:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/clave now.app"
   ```

   This only removes the mark macOS puts on files from the internet; it changes nothing else. Do it only for a copy you
   downloaded from the release page above.
4. Open **clave now** from Applications. A screen-cat icon appears in the menu bar: **Start** runs it, **Pair a phone…**
   shows a QR code for your iPhone. Turn on **Open at login** there if you like.

The app runs the feed with the `node` on your `PATH` and logs to `~/Library/Logs/clave-now.log`. Its own files are inside the
app, in `/Applications/clave now.app/Contents/Resources/app`.

## Connect Claude Code

Two entries in `~/.claude/settings.json` feed the board. Both post only to this Mac.

The status line, so each session reports its cost, context and usage:

```json
"statusLine": {
  "type": "command",
  "command": "\"/Applications/clave now.app/Contents/Resources/app/statusline.sh\"",
  "refreshInterval": 5
}
```

The script posts each session's data to this Mac only (port 47333) and prints a short line in the terminal. Already using another status line? Put its command after the script's, and its line is shown instead: `"command": "\"/Applications/clave now.app/Contents/Resources/app/statusline.sh\" /path/to/other-statusline.sh"`. To remove it, delete that one entry (or put the other command back on its own).

The hooks, so the map can follow each session's tool calls, questions and answers. Add this command to each of these events, next to any hooks already there, and `session-end.sh` to `SessionEnd` so a closed session leaves the board at once:

```json
"hooks": {
  "SessionStart":       [{ "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "UserPromptSubmit":   [{ "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "PreToolUse":         [{ "matcher": "*", "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "PostToolUse":        [{ "matcher": "*", "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "PostToolUseFailure": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "Notification":       [{ "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "Stop":               [{ "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "SubagentStop":       [{ "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "PreCompact":         [{ "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" }] }],
  "SessionEnd":         [{ "hooks": [{ "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/work-map.sh\"" },
                                     { "type": "command", "command": "\"/Applications/clave now.app/Contents/Resources/app/session-end.sh\"" }] }]
}
```

The quotes inside the command are needed: the app's name has a space. New Claude Code sessions pick the entries up.

The hook posts the event to the work map server on this Mac in the background and ends at once, so Claude never waits for it, and it prints nothing, so it never decides anything. The server keeps only a short name of each call, made by lot-map's own rules: the last two parts of a file's path, a web host, the description Claude wrote for a command. Never a command line, a file's text or a prompt. For a session's name it reads the title Claude Code keeps in the session's transcript, and nothing else from it. To remove it, delete those entries.

## Connect clave

The clave view needs your personal API token and three names:

1. Make a token at [clave.one/account/tokens](https://clave.one/account/tokens) (it starts with `bwt_` and is shown once),
   copy it, and save it from the clipboard, so it never shows on screen or in your shell history:

   ```bash
   mkdir -p ~/.config/clave-now && pbpaste > ~/.config/clave-now/clave-token && chmod 600 ~/.config/clave-now/clave-token && printf '' | pbcopy
   ```

2. Say which organization, and the names clave uses for you, in `~/.config/clave-now/config.json`:

   ```json
   { "clave": { "org": "dotlabs", "handle": "basri", "names": ["Basri"] } }
   ```

   `handle` finds your agents' work (`software@basri`), `names` finds yours. Restart clave now from the menu.

The view only reads. To decide an approval or answer a question, open the item in clave.

## The bar screen (optional)

- A Thermalright Trofeo Vision 9.16 LCD (1920 x 462 over USB-C). It is not a monitor, so it needs no video port.
- [trcc-linux](https://pypi.org/project/trcc-linux/) (`pipx install trcc-linux`, plus `brew install p7zip ffmpeg`). It talks to the screen.
- Playwright and its browser, once, in the app's folder:

  ```bash
  cd "/Applications/clave now.app/Contents/Resources/app" && npm install && npx playwright install chromium
  ```

With the screen plugged in, the menu bar app runs the screen and the phone page together.

## From source

```bash
git clone https://github.com/dotlabshq/clave-now.git && cd clave-now
npm install              # only for the bar screen
menubar/build.sh         # builds /Applications/clave now.app, pointing at this checkout
```

In a checkout, the hooks and the status line use the checkout's path, `config.local.json` next to `lcd.cjs` wins over
`~/.config/clave-now/config.json`, and `menubar/release.sh` builds the release zip from `HEAD`.

The map's drawing code comes from the [lot-map](https://github.com/alexeyw/lot-map) plugin (`claude plugin install lot-map --marketplace alexeyw/lot-map`); the release carries a built copy, so the app does not need the plugin.

## Run

```bash
node lcd.cjs              # keep the screen up to date
node lcd.cjs --preview    # write a few pictures to the temp folder and exit
node lcd.cjs --no-screen  # no bar screen: only the phone page (see On an iPhone)
```

It starts the local trcc API on port 8765 if that is not running, and sends about 12 pictures a second.

Options (environment variables):

| Variable | What it does | Default |
| --- | --- | --- |
| `PIN` | Show one session, by part of its name, instead of choosing | none |
| `FPS` | Pictures a second | 12 |
| `VIEWS` | The extra views that fade in over the board, in turn: `dial`, `flip`, `review` | `dial,flip,review` |
| `VIEW_EVERY` | Seconds from one extra view to the next; `0` turns them all off | 60 |
| `VIEW_FOR` | Seconds each extra view stays up before it fades back to the board | 10 |
| `PR_OWNER` | The GitHub organisation or user whose pull requests the review view counts (needs `gh` logged in) | none, so no review view |
| `SHOW` | `dial`, `flip` or `review` keeps that view up, to look at it | off |
| `DESIGN` | A whole different layout: `hud` (the main page), `lanes`, `board`, `orbs`, `cluster` or `matrix` (prototypes in `designs/`) | `hud` |
| `DESIGN_TOUR` | Seconds per design: cycle through all of them, with the name shown top left | off |
| `THEME` | Colours for the `hud` design: `hud`, `terminal`, `blueprint`, `neon`, `paper` or `minimal` (prototypes) | `hud` |
| `THEME_TOUR` | Seconds per theme: cycle through all themes, with the name shown top left | off |
| `RAIN` | `1` turns on a falling-code background | off |
| `TRCC_DEVICE` | USB id of the screen | `0416:5408` |
| `API_PORT` | Port of the trcc API | 8765 |
| `STATUS_PORT` | Port that `statusline.sh` posts to | 47333 |
| `WORK_MAP_URL` | The work map server | `http://127.0.0.1:47331` |

## The extra views

Most of the time the screen shows the board. Every minute it fades to one extra view for ten seconds and fades back, taking them in turn, so each comes round every three minutes. A question waiting on you always wins: an extra view never covers one, and it fades out if one arrives.

With no Claude Code session running, the board has nothing to show, so the screen rests on the CPU and memory dial instead (the flip clock if the dial's artwork is missing). The other views still take their turns over it, and the board comes back the moment a session starts. The empty board's waiting message appears only with both the dial and the flip clock turned off.

- **Flip clock:** hours, minutes and seconds on split-flap tiles, with the date.
- **Review queue:** how many pull requests wait for your review (amber when above zero), and your own open ones as a ring like the sprint dial. Each spoke is one pull request, as long as it has been open (square root of the days, so a very old one does not squash the rest), oldest first from the top. The mark at its tip is the stage: filled is ready to merge (approved), a ring is waiting for review, half filled is changes requested, a dashed ring is a draft, and a red badge means failing checks. Beside the ring, a row of marks per repository. Colour is the repository: name up to a few in `config.local.json` as `"prRepos": { "my-backend": { "label": "BACKEND", "colour": "#a98bff" } }`, or the two with the most open get violet and pink; the rest are grey. Never titles. Needs `gh` logged in and your organisation in `config.local.json`: `{ "prOwner": "your-org" }`. That file stays out of git. Without it this view is skipped.
- **Calendar:** the next meeting with a countdown (amber in the last ten minutes and while you are in one), who and how many, what comes after it, and today as a strip with a marker for now, plus the agenda. In the ten minutes before a meeting it takes a slot of its own every minute. It reads `~/.cache/clave-now/calendar.json`: `{ "at": <ms since 1970>, "events": [ { "title": "Daily Huddle", "start": "2026-11-26T10:00:00Z", "end": "2026-11-26T10:30:00Z", "allDay": false, "people": 8, "video": true } ] }`. Anything can write that file, and whatever writes it decides which calendar is shown, so point it at your work calendar only. A file not refreshed for 12 hours is ignored. On a screen others can see, set `"calendar": { "showTitles": false }` in `config.local.json` to show "Meeting" instead of titles.
- **clave:** what waits on you in [clave](https://clave.one) on the left: approvals and questions assigned to you (and, for an owner or admin, approvals assigned to nobody), with the item and the reason. On the right, the work in flight: your items and your agents', their state, plus how many reviews are yours and how many projects are frozen. A request that was not there before takes the screen for 30 seconds (the phone jumps to its page), after a waiting Claude question and a meeting alert. clave's live stream brings changes within seconds; a full read runs every 5 minutes as well. Needs your personal API token from clave's `/account/tokens` in `~/.config/clave-now/clave-token` (mode 600, or `CLAVE_TOKEN`) and in `config.local.json` the organization, your handle and any other name clave uses for you: `{ "clave": { "org": "dotlabs", "handle": "basri", "names": ["Basri"] } }`. clave knows a personal token only by your user id, so the view finds your items (owner `Basri`) and your agents' (`software@basri`) by these names. Read only: to decide, open the item in clave. Without a token or an org this view is skipped.
- **Sprint:** the current Notion sprint: days left, how far through it you are, tasks done, points, urgent and bug tasks not done, and the tasks counted per status. Beside the count of tasks added since the sprint began, one small bar per sprint day shows how many were created that day (by Notion's created time, so a task moved in from an older sprint does not count). A GitHub or Notion mark in the bottom right corner says where each view's numbers come from. It finds the sprint whose "Sprint status" is Current, so it follows the board week to week with no change here. Needs a read-only Notion integration shared with the board. Put its token in `~/.config/clave-now/notion-token` (or `NOTION_TOKEN`), and the two database ids under `notion` in `config.local.json`: `{ "notion": { "sprintsId": "...", "tasksId": "...", "userId": "optional, to count your own tasks" } }`. Without them this view is skipped.
- **CPU and memory dial** (below).

GitHub and Notion are fetched every 10 minutes (`pullsEvery`, `notion.every` in minutes). A little out of date is fine for a desk screen.

## The CPU and memory dial (optional)

A dial with this Mac's CPU and memory use.

The dial's artwork is a theme shared by someone else, so it is not in this repo. To turn it on, put two files in `~/.cache/clave-now/`:

- `dial.webm`: the theme's video, 1920 x 462, in a format the browser plays. From an mp4: `ffmpeg -i dial.mp4 -an -c:v libvpx-vp9 -b:v 0 -crf 30 -pix_fmt yuv420p dial.webm`
- `dial-mask.png`: the theme's overlay picture (the lines and the CPU and MEM words), drawn from the left edge plus 320 pixels

Without them there is no dial, and nothing else changes. The numbers are drawn by the page, in the same place as the theme draws its own.

**Weather.** `config.local.json` takes `"weather": { "lat": 51.5, "lon": -0.12, "name": "London", "auto": true }`. With `auto` the feed finds the city from this Mac's network address on every pull (every 20 minutes), so the tile follows you, and the configured place is the fallback. Weather.app has no API, so this stands in for it. The readings come from Open-Meteo.

## On an iPhone

An iPhone held sideways can be a clave now screen too, like StandBy. Swipe left and right between its screens:

| | |
| --- | --- |
| ![Clock and calendar](docs/phone-clock.png) | ![The session in focus](docs/phone-board.png) |
| ![Sessions waiting for you](docs/phone-you.png) | ![Your turn in clave](docs/phone-clave.png) |

- **Clock:** an analog clock with the month, the time in big digits with the date, and today's meetings with a countdown to the next one.
- **Claude:** the same board as the bar screen, a part at a time: the session in focus with the work map, then the sessions waiting for you with your usage. The review queue and the sprint follow, two screens each, when they are set up.

It switches by itself: while a session works or waits for you it stays on the board, and a question brings up the sessions waiting for you at once. With nothing working or waiting for two minutes it goes back to the clock, and work brings the board back. After a swipe of yours it leaves the screen alone for three minutes (a new question still wins).

The phone page is served by the feed, so it runs whenever `node lcd.cjs` does, and the menu bar app keeps it running with no bar screen plugged in. By hand, without the bar screen:

```bash
node lcd.cjs --no-screen   # or: npm run phone. No browser, no trcc, and no npm install needed.
```

It prints an address for each of this Mac's network names. Open one in Safari on the phone (same network). A Safari tab cannot go full screen, so add it as an app: Share > Add to Home Screen, keep "Open as Web App" on, then open clave now from the Home Screen. It opens sideways with no Safari bars and no status bar.

The page asks iOS to keep the screen on, which iOS grants only after a touch: while it has not, a quiet line at the top says "Tap once to keep the screen on". Low Power Mode refuses it, and so do Home Screen apps before iOS 18.4; then set Settings > Display & Brightness > Auto-Lock to Never. Leave the phone on a charger.

The page is open to the network, so the address carries a pairing key (`?k=...`); the first visit with it leaves a cookie for the rest. The key is made on first run in `~/.config/clave-now/phone-key`. Delete that file to make a new key; every phone then needs the new address. This Mac itself needs no key (`http://127.0.0.1:47334/`). The board's live work map is passed through from the work map server, which itself only listens on this Mac. `PHONE_PORT` changes the port (47334); `PHONE=0` or `"phone": false` in `config.local.json` turns the phone page off. The month and the dates follow the phone's language; `&lang=en` in the address overrides it.

## How it works

1. `work-map.sh` posts each Claude Code hook event to the work map server (`workmap/server.cjs`), which keeps a board per session in lot-map's shape and streams it. Its `map.js` is lot-map's drawing code, which the server builds into `workmap/vendor/` from the installed lot-map plugin when it starts (`workmap/vendor.mjs`), and again after lot-map is updated. That folder is not kept in git.
2. `lcd.cjs` opens `lcd.html` in a headless browser at the work map server's own address, so the page can use the server's live stream and its `map.js`.
3. About 12 times a second it takes a picture of the page and sends it to the screen through the local trcc API.
4. `statusline.sh` runs inside every Claude Code session. It posts that session's data (cost, context, limits, cache, pull request) to a small receiver in `lcd.cjs`, which hands it to the page.

Measured on a Mac: a picture takes about 22 ms to capture and 61 ms to send, so about 12 a second. The screen shows plain pictures, so there is no touch and nothing to click.

## Day to day

- **Menu bar app (`menubar/build.sh`, installs `/Applications/clave now.app`):** a still screen-cat icon. It runs the feed in the mode that fits: with the bar screen plugged in, `node lcd.cjs` (the screen and the phone page); with none, `node lcd.cjs --no-screen` (the phone page alone, with the driver stopped, so nothing is drawn, sent or retried), and back when the screen returns. The menu says whether the screen runs and how many phones have the page open. **Pair a phone…** shows the page's address as a QR code for the phone's camera. **Phone page** turns it off, and then the feed stops with the screen as it used to. **Quit and stop clave now** (⌘Q) ends everything; **Quit, keep clave now running** appears while it runs. Start, stop and restart, **Refresh data now**, choose what the screen shows (including "only this one" and **Session titles and file names**, which blurs the words that could name a customer), open at login. After **Stop** nothing starts again by itself.
- **`clave-now refresh`:** the same as Refresh data now, from a terminal. `clave-now status` says whether the feed is running.
- **Hooks (in `~/.claude/settings.json`):** `statusline.sh` (live data), `auto-title.sh` (UserPromptSubmit: names a session from its first words, then a short Haiku title after your third prompt, never touching a name you set), `session-end.sh` (SessionEnd: a closed session leaves the board at once).
- **Caches in `~/.cache/clave-now/`:** `sprint.json` (the Notion sprint; written by the feed with a Notion token, or by hand), `github.json` (the latest pull request counts and when they were fetched), `calendar.json`, and `sprint-history.jsonl` (one line each time your closed count changes, the start of a closed-per-day graph).
- **Self-healing:** the feed starts the work map server if it is down, and reloads the page if its script did not start. When the screen hangs, it pauses and restarts trcc every 30 seconds (killed outright, since a trcc told to quit mid-retry can crash in libusb) until the cable is replugged. It adds Homebrew's folders to its PATH, so `gh` is found when the menu bar app starts it.

## Limits

- A session counts as "your turn" when Claude asks a question (the question tool) or waits for a permission, which the work map learns from the Notification hook.
- The 5 hour usage value only appears once your account reports a five hour window. Each bar keeps its last known value.
- Cost is an estimate at list price, as Claude Code reports it.
- Tested on a Mac only.

## Files

- `lcd.cjs`: the feed that draws the page and sends pictures to the screen
- `lcd.html`: the page, 1920 x 462
- `statusline.sh`, `work-map.sh`, `auto-title.sh`, `session-end.sh`: the Claude Code hooks
- `workmap/`: the work map server (`server.cjs`) and `vendor.mjs`, which builds lot-map's drawing code into `vendor/` (not in git)
- `clave-now`: the command line (`refresh`, `status`)
- `phone/`: the iPhone page (`index.html`, its icon) and its server (`server.cjs`, started by `lcd.cjs`)
- `menubar/`: the menu bar app (`ClaveNow.swift`, `build.sh` for a checkout, `release.sh` for the release zip, `make-icon.cjs` and the icon)
- `calendar.swift`, `locked.swift`: small Mac helpers for the calendar and the lock state
- `docs/`: the screenshots in this file, taken from made-up data
- `designs/`: prototypes of five different layouts (`lanes`, `board`, `orbs`, `cluster`, `matrix`) and `core.js`, the live data and state logic they share

## Licence

MIT, see `LICENSE`. The running cat frames in `assets/runner/` are RunCat365's, under Apache 2.0 (see `NOTICE`).
