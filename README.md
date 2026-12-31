**English** | [Ελληνικά](README.el.md)

# Portfolio with Luna

A lightweight personal portfolio website. Luna, a French bulldog mascot, greets visitors in a
retro game style. The back end is Python (FastAPI); the front end is plain HTML, CSS and JavaScript.

## Features

- **Breathing:** while she sits, Luna's body gently rises and falls every 3 seconds, with her paws in place.
- **Fun facts:** after 12 quiet seconds on the home page, Luna tells one of 50 animal facts, in Greek or English,
  and none repeats before all have been told. Any click or typing restarts the countdown, and it stops while
  a panel (weather, calculator, AI chat) or the game is open.
- **Guided tour:** "Tell me about the site" is a tour in four short cards inside the speech bubble, with a
  "Next ▶" button: the introduction, the Retro / Space themes, the games and tools, the AI chat and weather.
- **Petting:** click Luna and she wiggles happily, with her paws in place, and says one of 10 playful lines.
- **Talking mascot:** a typewriter speech bubble, with Luna's mouth opening and closing while she talks.
  Click the bubble or press `Esc` to skip the typing.
- **Six choices:** learn about the site, games, the calendar and reminders, use the food calculator, ask about the
  weather, or ask Luna (AI).
- **Food calculator:** give the dog's name, weight, age (puppy, adult, senior) and activity to get daily
  calories, grams of dry food and ml of water. Logged-in users can save one dog to their profile; on later
  visits the form is already filled in, and Luna mentions the dog when the calculator is opened.
- **Greeting:** Luna welcomes logged-in visitors back by their username.
- **"Ask Luna (AI)":** type a question about any animal (pets or wildlife, behaviour, training, care), and Luna answers in the
  bubble in 1-2 sentences, in Greek or English like the question. Questions unrelated to animals are politely refused.
  She also talks about herself (her looks, home, dad and favourite things); her age is worked out from
  her birthday, 14 August 2023.
  It uses Google Gemini and needs a `GEMINI_API_KEY`.
  It remembers the last 6 messages, so follow-up questions such as "can you give a number?" work.
- **"How's the weather?":** type a city (Athens by default) or pick Athens, Thessaloniki or London.
  Luna answers with the real temperature and sky, in Greek or English, and suggests a walk or staying in.
  The data comes from [WeatherAPI.com](https://www.weatherapi.com/) and needs a `WEATHER_API_KEY`.
- **Privacy and account deletion:** every page links to a Greek and English privacy policy. Logged-in users can
  delete their account there, after typing their password. It erases the account, reminders, saved dog and
  the scores under that name, for good. The administrator's account cannot be deleted this way.
- **Accounts:** sign up and log in. Passwords are hashed with Argon2; the session is a JWT in an
  `HttpOnly`, `SameSite=Strict` cookie that lasts 7 days.
- **Calendar and reminders:** logged-in users keep reminders with a title, a category (Birthday, Doctor,
  Personal, Pet), a date, an hour (10:00 by default), an optional note and yearly repetition. Only they see them.
- **Notifications outside the app:** "🔔 Turn on Notifications" delivers reminders as Web Push to the device,
  even when the app is closed. They can also come by email (Resend), after the user confirms the address through
  the link sent to it.
- **Add to Phone:** every reminder downloads as an `.ics` file for the device's own calendar.
- **Luna remembers:** when there is a reminder today, it is the first thing in her speech bubble.
- **Luna's birthday 🎂:** it is in everybody's calendar, 14 August at 10:00. On that day the home page has a cake
  and confetti.
- **Look:** pixel-art sky and grass on the home page and in the game, a warm cream background elsewhere, white cards with soft shadows, coral and green accents.
- **Admin page:** the administrator deletes scores, and cannot see users' reminders.
- **Statistics:** live cards for users, reminders, devices with notifications, the most popular category and the
  highest score.
- **Game, "Run, Luna!":** jump over obstacles and collect bones (10 points), dog
  biscuits (15), balls (20) and sausages (25). Some float high, for a jump; others lie on the ground, well clear of
  the obstacles, and the points pop up over Luna's head. `Space`, `↑` or tap to jump;
  hold for a higher jump. Touch screens also get a Jump button.
- **Retro / Space theme:** a button next to GR/EN turns the whole site into a dark starry space with glass cards
  and neon borders, and Luna puts on her space helmet. The choice is remembered in the browser.
- **Games:** the "Games" button shows three cards, in both themes: "Run, Luna!", "Luna Frogger" and Space Invaders.
  Each has its own Top 10.
- **Game, "Luna Frogger":** get Luna across a road of cars and bikes and a river of moving logs to her bowl. Arrow
  keys, or a four-way pad on touch screens. A step forward to new ground is worth 10 points; the bowl is worth 100
  and starts a faster level. Three lives.
- **Space Invaders:** Move with `←` `→` or
  `A` `D`, shoot with `Space` or `↑`, or, on a touch screen, use the buttons or drag. Three lives, ever faster waves and a golden
  bone worth 100 points. It has its own Top 10, saved the same way as below.
- **Top 10 leaderboard:** stored in SQLite and refreshed every 5 seconds while the game is open.
  Logged-in players are saved under their username; guests are asked for a name.
- **Greek and English:** a GR/EN switch at the top right. The choice is remembered in the browser.
- **Installable app (PWA):** "Luna Pet Care & Games" can be added to the home screen of Android, iPhone and iPad
  and opens full screen, without the browser's bars. Without a connection the pages and games still open;
  accounts, reminders, scores, weather and chat need the server.
- **Touch buttons in the games:** on touch screens, "Run, Luna!" shows a big Jump button, and Space Invaders shows
  left, right and Fire. Hold Fire to keep shooting. In landscape the buttons sit on both sides of the game.
- **Full-screen games:** on phones and tablets the game fills the screen, with the score and a "✕ Close" button on
  top and no scrolling while playing. The Top 10 is below, between games.
- **Phones and tablets:** separate layouts for portrait and landscape, and room for notches.
- **Accessibility and mobile:** responsive layout, keyboard support, and no typing animation when
  the device asks for reduced motion.

## Running it

Requires Python 3 (developed with 3.14). The commands are for Windows PowerShell.

First time only:

```powershell
python -m venv .venv
.\.venv\Scripts\python -m pip install -r backend\requirements.txt
```

Start the server:

```powershell
.\.venv\Scripts\python -m uvicorn backend.main:app
```

Then open http://127.0.0.1:8000. Stop it with `Ctrl+C`. While working on the back end, add `--reload`.

On macOS or Linux, use `.venv/bin/python` in place of `.\.venv\Scripts\python`.

## Installing on a phone or tablet

Browsers install a web app only from an **HTTPS** address (or `localhost` on the same computer). Opening your
computer's IP over plain `http://` on a phone shows the site, but without offline use and without Android's
install option. Publish the site behind HTTPS (see Docker below) first.

- **Android (Chrome):** menu ⋮ → "Install app" or "Add to Home screen".
- **iPhone / iPad (Safari):** Share button → "Add to Home Screen".
- **Computer (Chrome, Edge):** the install icon in the address bar.

The service worker asks the server first and uses its saved copy only offline, so edits show up as before.
When you add a front-end file, add it to the list in `frontend/service-worker.js`. The icons in
`frontend/assets/icons/` are made from `originals/dog-closed.png`.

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
  main.py             App entry point; serves the API and the front end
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
Dockerfile            Production image
frontend/
  index.html          Home page and game dialog
  manifest.json       Name, icons and colours of the installable app
  service-worker.js   Installation and offline copy
  login.html          Log in / sign up
  calendar.html       Calendar and reminders
  bookings.html       Old address, leads to the calendar
  admin.html          Administrator page
  privacy.html        Privacy policy and account deletion
  css/                theme (colours), style, game, lang, account, pages, date-field, reminders, celebrate, admin, weather, chat, calculator, space-theme, breathing, analytics, tour, pet, touch-controls, frogger, game-picker, responsive, footer, game-fullscreen
  js/
    main.js           Luna's dialogue and choice buttons
    i18n.js           Language switching
    api.js            Requests to the server
    account.js        Account links, current user
    login.js          Log in / sign up form
    reminders.js      The calendar page
    push.js           Turning notifications on for the device
    today.js          What Luna says first, and her birthday
    admin.js          Administrator page
    date-field.js     Date input shown as dd-mm-yyyy
    dates.js          Date formatting
    footer.js         The links at the bottom of the pages
    privacy.js        The account deletion form
    game.js           The game
    treats.js         What Luna collects in "Run, Luna!" and the points that pop up
    touch-controls.js The games' on-screen buttons
    pwa.js            Registers the service worker, status bar colour
    leaderboard.js    Reading and saving scores
    sprites.js        Pixel art
    facts.js          Fun facts when the home page is idle
    tour.js           The four-step tour of the site
    pet.js            Clicking Luna
    analytics.js      Admin statistics cards
    space-invaders.js The Space Invaders game
    frogger.js        The Luna Frogger game
    game-picker.js    The three game cards
    theme.js          Theme switch and helmet images (theme-init.js applies the theme before drawing)
    weather.js        City panel and Luna's weather answers
    chat.js           Question panel and Luna's AI answers
    calculator.js     Food calculator panel and saved dog
    strings/          Texts in both languages (home, game, account, reminders, admin, weather, chat, calculator, theme, space-invaders, facts, analytics, tour, pet, touch-controls, frogger, game-picker, privacy)
  assets/             Images and the Press Start 2P font (licence in fonts/OFL.txt)
originals/            Original PNG artwork (not served)
space-dog-*.png       Original helmet artwork (copies in frontend/assets/images/)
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

On iPhone and iPad, notifications need iOS 16.4 or later and the app on the Home Screen. Logging out stops the
notifications on that device.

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
- Change the admin password and serve the site over HTTPS.
- There is no limit on login attempts, sign-ups, score submissions or weather requests.
- Chat questions are sent to Google. On the free tier Google may use them to improve its products
  ([terms](https://ai.google.dev/gemini-api/terms)).
- The chat has no daily total, so many addresses together can still use up the key's quota. Behind a
  reverse proxy, configure uvicorn to pass on the visitor's IP, or everyone shares one limit.
- The topic restriction is an instruction to the AI: it can sometimes be talked round, and answers can be wrong.
- The weather panel shows the "Powered by WeatherAPI.com" link; check the plan's
  [terms and limits](https://www.weatherapi.com/terms.aspx) for your use. The endpoint has no rate limit of its own.
- The privacy policy (`frontend/privacy.html`) gives `lunathefrenchiebull@gmail.com` as the contact address. Keep the text
  true when the site starts keeping something new. It is not legal advice.
- Scores are calculated in the browser, so a technical user can submit a fake one.
- There is no filter for offensive names, and no password reset.
- Logging out clears the cookie, but a copied token stays valid until it expires.
