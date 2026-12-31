**English** | [Ελληνικά](README.el.md)

# Luna Pet Care & Games

A mobile app with Luna, a French bulldog mascot, and the API behind it. This repository holds both:

- `mobile-app/`: the app, made with Godot 4.8 (GDScript) for Android phones and tablets.
- `backend/`: a pure API server in Python (FastAPI), deployed on Render at `https://naughtyluna.com`.

There is no website: the server answers only under `/api/`.

## The app

- **Home:** Luna greets you in a speech bubble, gives a short tour and leads to the five sections.
- **Games:** "Run, Luna!", "Luna Frogger", "Space Luna: Invaders", "Luna Catch!" and "Luna Memory", each with an
  online Top 10 and local records.
- **Calendar and reminders:** kept on the phone. On Android they arrive as notifications, also with the app closed; a
  reminder can also be copied to the phone's own calendar. Luna's birthday, 14 August, is in everybody's.
- **Home screen widgets (Android, 4×2):** "Luna & Time" shows a clock, the date and today's reminder or a cheerful
  line. "Luna & Weather" shows the weather of the last city looked up in the app (Athens at first) and today's
  reminder. A tap opens the app.
- **Food calculator:** daily calories, dry food and water, worked out on the phone.
- **Weather** and **"Ask Luna (AI)":** through the API. On the weather and food calculator screens Luna says the
  result herself. The weather screen has buttons for Athens and Thessaloniki, and ⭐ Save keeps a place of your own as a third one
  below them (saving another replaces it). Held sideways, the chat shows her on the left, with her answer over the question on the right.
- **Log in:** for accounts that already exist. The app has no sign-up or account deletion screen yet; the API
  offers both.
- **8-bit sounds** for buttons, Luna's bark and the games, with their own switch and volume bar. A reminder's
  alarm is heard even when sounds are off.
- **Chiptune music** in four loops: a gentle one for the menu, the tools and Luna Memory, a lively one for the action
  games and a floating one for the invaders (and for Luna Memory in Space mode). In Space mode "Run, Luna!" and
  "Luna Catch!" play a synth version of the lively tune; "Luna Frogger" keeps the original. It has its own
  switch and volume bar.
- **Sound settings:** the ⚙️ button on the home screen opens a window with music and effects, each with on/off and a
  0-100% volume bar. The bars start at 70%, the normal level; 100% is a little louder (+5 dB). The choices are saved.
- **Greek and English**, **Retro / Space** themes, portrait and landscape. One button on the home screen switches
  the language (🌐 GR / EN) and one the theme (☀️ Retro / 🚀 Space); each shows what is on.

Settings, records, the dog and the calendar work offline and stay on the phone (`user://save_data.json`).
Weather, chat, login and the online Top 10 need the server.

## Running the app

1. Install [Godot 4.8](https://godotengine.org/download).
2. In the project manager, import `mobile-app/project.godot`.
3. Press `F5`.

The app talks to `https://naughtyluna.com`. To use a local server, change `base_url` in
`mobile-app/scripts/api_client.gd` (only for testing). To build for Android, add an Android export preset in Godot
(Project → Export) with **Use Gradle Build** turned on, after Project → Install Android Build Template. It needs the
export templates and the Android SDK. Keep keystores out of git.

The sound effects and music in `mobile-app/assets/sounds/` are generated, not downloaded. To change them, edit and run
`python mobile-app/tools/make_sounds.py`. The effects are WAV; the music is Ogg Vorbis (needs soundfile, in
`backend/requirements-dev.txt`), because looping WAV music closed the app on Android.

### App icon

Luna's happy face on a retro sunburst. To change it, edit and run `python mobile-app/tools/make_icons.py` (needs
Pillow, in `backend/requirements-dev.txt`). It writes `mobile-app/icon.png` (the project icon) and `mobile-app/icons/`:
the Android launcher icons, including the adaptive and themed (one-colour) ones. The export plugin hands them to the
Android export, so the preset needs no setting up.

### Widgets and notifications

They are native Kotlin in `mobile-app/addons/luna_android/`. Its export plugin copies the code into the build and
declares the receivers, permissions and the WorkManager library, so nothing under `mobile-app/android/` (generated,
not in git) is edited by hand. Without **Use Gradle Build** the APK has neither.

- To add a widget, long-press the home screen → Widgets → the app.
- The weather updates about every half hour; Android may delay it to save battery. After 3 hours without an answer
  the widget stops showing the old weather.
- The date on the clock widget follows the phone's language; the other texts follow the app's.
- On Android 13 or later the app asks for permission to notify when there is a reminder.
- The `USE_EXACT_ALARM` permission makes reminders punctual. Google Play allows it only for alarm and calendar apps;
  remove it in `export_plugin.gd` if a store review objects (reminders may then be some minutes late).

## Running the server

Requires Python 3 (developed with 3.14). The commands are for Windows PowerShell, from the repository root.

First time only:

```powershell
python -m venv .venv
.\.venv\Scripts\python -m pip install -r backend\requirements.txt
```

Start the server:

```powershell
.\.venv\Scripts\python -m uvicorn backend.main:app
```

Then open http://127.0.0.1:8000/api/health, or http://127.0.0.1:8000/docs for the interactive API reference.
Stop it with `Ctrl+C`. While working on it, add `--reload`.

On macOS or Linux, use `.venv/bin/python` in place of `.\.venv\Scripts\python`.

## Tests

```powershell
.\.venv\Scripts\python -m pip install -r backend\requirements-dev.txt
.\.venv\Scripts\python -m pytest
```

They cover login, reminders and their hourly check, the food calculator, the chat rate limit, the weather cache and
the admin statistics. They use a temporary database and never call an outside service.

## Docker (production)

```sh
docker build -t luna .
docker run -d --name luna -p 8000:8000 -v luna-data:/data \
  -e SECRET_KEY=<long random text> -e ADMIN_PASSWORD=<your password> luna
```

- The container does not start without `SECRET_KEY` and `ADMIN_PASSWORD`. Add `-e GEMINI_API_KEY=...` and
  `-e RESEND_API_KEY=...` for the chat and the emails, or pass `--env-file` with a file of your own.
- The database is in the `/data` volume, and it runs as an ordinary user.
- Put it behind an HTTPS reverse proxy and set `FORWARDED_ALLOW_IPS` to the proxy's address. Without that,
  all visitors share one rate limit and the login cookie is not marked `Secure`.
- Keep it to one container and one worker: rate limits and caches are kept in memory.

## Folder structure

```
backend/
  main.py             App entry point; the API routes
  config.py           Settings and secret key
  database.py         Database connection
  models.py           The scores table
  scores.py           Leaderboard router and validation
  space_scores.py     Space Invaders leaderboard router and table
  frogger_scores.py   Luna Frogger leaderboard router and table
  catch_scores.py     Luna Catch leaderboard router and table
  memory_scores.py    Luna Memory leaderboard router and table
  users.py            Users table, password hashing, JWT
  auth.py             Sign up / log in router
  reminders.py        Reminders: table, rules, API, .ics file
  notifications.py    Web Push, email (Resend) and the hourly check
  generate_vapid.py   Creates the notification keys
  drop_bookings.py    Migration: removes the table of the old appointments
  analytics.py        Admin statistics
  admin.py            Admin router
  weather.py          Weather router (calls WeatherAPI.com)
  weather_places.py   Greek names of places
  account.py          Account deletion router
  cors.py             Allowed origins
  chat.py             AI chat router (Gemini), system prompt and rate limit
  calculator.py       Food calculator router and the saved dogs table
  requirements.txt    Python dependencies
  requirements-dev.txt  Also what the tests need
tests/                Automated tests (pytest)
Dockerfile            Production image of the API
mobile-app/
  project.godot       Godot project
  scenes/             One scene per screen and game
  scripts/            GDScript; api_client.gd is the only one that talks to the server
  assets/             Luna's pictures
  addons/luna_android/  Android widgets and notifications (Kotlin) and their export plugin
  CLAUDE.md           Rules for the AI assistant in the app
CLAUDE.md             Standing rules for the AI assistant
```

## Accounts and settings

There is no default password. The administrator account is created at startup only when `ADMIN_PASSWORD`
is set; without it there is no administrator. Its name is `ADMIN_USERNAME` (3-12 characters), `admin` if not
set. Changes apply at the next start; after a change of name, the old account becomes an ordinary one. Nobody
can sign up with these names. A name that already belongs to an ordinary account is not promoted. Removing
the settings does not delete an account that already exists.

Settings are read from environment variables or a `.env` file (see `.env.example`; never committed):

| Name | Meaning |
|---|---|
| `SECRET_KEY` | Signs login tokens. Generated and written to `.env` on first run. |
| `ADMIN_USERNAME` | Name of the administrator, `admin` by default |
| `ADMIN_PASSWORD` | Password of the administrator. Without it, the account is not created. |
| `TIMEZONE` | Business time zone, `Europe/Athens` by default |
| `DATABASE_URL` | Another database, such as PostgreSQL on Neon: `postgresql://...` (environment variable only) |
| `WEATHER_API_KEY` | [WeatherAPI.com key](https://www.weatherapi.com/my/) for the weather panel. Without it the weather is off. |
| `GEMINI_API_KEY` | [Google Gemini key](https://aistudio.google.com/apikey) for the AI chat. Without it the chat is off. |
| `GEMINI_MODEL` | Gemini model, `gemini-3.5-flash-lite` by default |
| `RESEND_API_KEY` | [Resend key](https://resend.com/api-keys) for reminder emails. Without it none are sent. |
| `EMAIL_FROM` | Sender, `Luna <onboarding@resend.dev>` by default. That one only delivers to your own Resend address; to email anyone, verify a domain in Resend and use an address on it. |
| `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY` | Keys of the notifications (see "Notifications") |
| `VAPID_EMAIL` | Contact address for the push services |
| `CRON_SECRET` | Protects the hourly check |
| `SITE_URL` | Address of the site for links in emails, `https://naughtyluna.com` if not set |

Settings are read when the server starts, so restart it after changing them.

## Food calculator

Resting energy is `RER = 70 × kg^0.75` kcal, and the daily need is `DER = RER × factor`:

| Age | Low | Normal | High |
|---|---|---|---|
| Puppy | 2.0 | 2.5 | 3.0 |
| Adult | 1.4 | 1.6 | 2.0 |
| Senior | 1.2 | 1.4 | 1.6 |

Dry food assumes 350 kcal per 100 g (rounded to 5 g). Water is 1 ml per kcal, including the water in food
(rounded to 10 ml). These are estimates for a healthy dog, not veterinary advice.

## Notifications

1. Create the keys (once; if you change them, every device has to turn notifications on again):

   ```powershell
   .\.venv\Scripts\python -m backend.generate_vapid
   ```

2. Put the three lines it prints, and a `VAPID_EMAIL`, in `.env` and in the server's environment variables.
3. Set up an outside cron (for example [cron-job.org](https://cron-job.org)) to call, **every hour**,
   `https://naughtyluna.com/api/reminders/run-notifications` with the header `Authorization: Bearer <CRON_SECRET>`.

Each call sends today's reminders whose hour has come (in `TIMEZONE`, `Europe/Athens` by default) and that have
not gone out this year. If nothing arrives, the next call tries again. If the cron does not run at all during a
day, that day's notification is lost.

Web Push served the old website; the mobile app does not use it.

## Reminder rules

- Title 1-80 characters, note up to 500, whole hours, up to 200 reminders per user.
- A past date is allowed only with yearly repetition. 29 February is celebrated on the 28th in other years.
- Up to 10 reminder emails a day per account, and 3 confirmation messages an hour.

## API

| Method | Path | Who | Description |
|---|---|---|---|
| `GET` | `/api/health` | anyone | Health check |
| `POST` | `/api/auth/register`, `/api/auth/login` | anyone | `{"username", "password"}` |
| `POST` | `/api/auth/logout` | anyone | Clear the session |
| `GET` | `/api/auth/me` | anyone | Current user, or `null` |
| `POST` | `/api/account/delete` | user | `{"password"}`, erases own account and its data |
| `GET` | `/api/scores` | anyone | The top 10 scores |
| `POST` | `/api/scores` | anyone | `{"score"}`, plus `"name"` for guests |
| `GET` | `/api/weather?city=` | anyone | Temperature, condition, and place names and sky in both languages |
| `POST` | `/api/chat` | anyone | `{"question"}` (2-300 characters) and optionally `"history"`: up to 6 earlier messages `{"role": "user"\|"assistant", "text"}`. Returns `{"answer"}` |
| `POST` | `/api/calculator` | anyone | `{"weight", "age", "activity"}`, returns calories, food and water |
| `GET`, `PUT` | `/api/calculator/profile` | user | Read or save own dog: `{"name", "weight", "age", "activity"}` |
| `GET`, `POST` | `/api/reminders` | user | List, or add `{"title", "category", "day", "hour", "note", "yearly"}` |
| `GET` | `/api/reminders/today` | user | Today's |
| `DELETE` | `/api/reminders/{id}` | user | Delete own |
| `GET` | `/api/reminders/{id}/ics?lang=` | user | Calendar file |
| `GET` | `/api/reminders/push-key` | anyone | Public VAPID key, or `null` |
| `POST` | `/api/reminders/subscriptions`, `.../remove` | user | Add or remove a device for notifications |
| `GET`, `PUT` | `/api/reminders/email` | user | Email for reminders |
| `POST` | `/api/reminders/email/confirm` | anyone | `{"token"}` of the emailed link |
| `GET`, `POST` | `/api/reminders/run-notifications` | cron | Sends what is due |
| `GET`, `POST` | `/api/space-scores` | anyone | Like `/api/scores`, for Space Invaders |
| `DELETE` | `/api/admin/space-scores/{id}` | admin | Delete a Space Invaders score |
| `GET`, `POST` | `/api/frogger-scores` | anyone | Like `/api/scores`, for Luna Frogger |
| `DELETE` | `/api/admin/frogger-scores/{id}` | admin | Delete a Luna Frogger score |
| `GET`, `POST` | `/api/catch-scores` | anyone | Like `/api/scores`, for Luna Catch |
| `DELETE` | `/api/admin/catch-scores/{id}` | admin | Delete a Luna Catch score |
| `GET`, `POST` | `/api/memory-scores` | anyone | Like `/api/scores`, for Luna Memory |
| `DELETE` | `/api/admin/memory-scores/{id}` | admin | Delete a Luna Memory score |
| `DELETE` | `/api/admin/scores/{id}` | admin | Delete a score |
| `GET` | `/api/admin/stats` | admin | Totals, most popular category, highest score |

Names are 3-12 characters (letters, digits, spaces and `. _ -`), passwords 8-128, and scores whole
numbers from 1 to 50,000. Guests cannot use the name of a registered user.

The weather endpoint answers `404 city_not_found` for an unknown city, `422` for a name shorter than 2 or
longer than 60 characters, and `503 weather_unavailable` without a key or when WeatherAPI.com cannot be reached.
A city's weather is reused for 15 minutes without asking again. WeatherAPI.com only understands Latin letters,
so `backend/weather_places.py` translates well-known Greek names and spells the others in Latin letters.

Browsers may call the API from `https://naughtyluna.com`, `https://www.naughtyluna.com` and
`http://127.0.0.1:8000` only (`backend/cors.py`; change the list there for another domain).

The chat allows 5 questions a minute for each IP address and each account (`429 rate_limited`, with
`Retry-After`). It also answers `429 quota_exceeded` when the key's Google quota is used up,
`503 chat_not_configured` without a key, `503 chat_unavailable` when Gemini does not answer, and
`502 no_answer` for an empty reply. The limit is kept in memory, so a restart clears it.

The database file `backend/portfolio.db` is created on first run and is not committed to git.

## Before publishing

- Reminder emails need a domain verified in Resend (`EMAIL_FROM`). The title and note pass through Resend.
  An older database loses its `bookings` table, with the old appointments, when the server starts.
- Change the admin password and serve the API over HTTPS.
- There is no limit on login attempts, sign-ups, score submissions or weather requests.
- Chat questions are sent to Google. On the free tier Google may use them to improve its products
  ([terms](https://ai.google.dev/gemini-api/terms)).
- The chat has no daily total, so many addresses together can still use up the key's quota. Behind a
  reverse proxy, configure uvicorn to pass on the visitor's IP, or everyone shares one limit.
- The topic restriction is an instruction to the AI: it can sometimes be talked round, and answers can be wrong.
- WeatherAPI.com may ask for a "Powered by WeatherAPI.com" link, which the app should then show; check the plan's
  [terms and limits](https://www.weatherapi.com/terms.aspx) for your use. The endpoint has no rate limit of its own.
- There is no privacy policy or account deletion page at the moment (the old ones were part of the website, and are
  in the git history). Google Play requires a privacy policy, and a way to delete an account if the app can create one.
- The email confirmation and push notification links of the reminders API point to `/calendar.html`, which no longer
  exists. The app keeps its calendar on the phone and does not use them.
- Scores are calculated on the phone, so a technical user can submit a fake one.
- There is no filter for offensive names, and no password reset.
- Logging out clears the cookie, but a copied token stays valid until it expires.
