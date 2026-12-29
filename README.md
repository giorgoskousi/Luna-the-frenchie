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
- **Six choices:** learn about the site, games, book Luna's appointment, use the food calculator, ask about the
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
- **"How's the weather?":** type a city (Athens by default) or pick Athens, Thessaloniki or London.
  Luna answers with the real temperature and sky, in Greek or English, and suggests a walk or staying in.
  The data comes from [WeatherAPI.com](https://www.weatherapi.com/) and needs a `WEATHER_API_KEY`.
- **Privacy and account deletion:** every page links to a Greek and English privacy policy. Logged-in users can
  delete their account there, after typing their password. It erases the account, appointments, saved dog and
  the scores under that name, for good. The administrator's account cannot be deleted this way.
- **Accounts:** sign up and log in. Passwords are hashed with Argon2; the session is a JWT in an
  `HttpOnly`, `SameSite=Strict` cookie that lasts 7 days.
- **Book Luna's Appointment:** logged-in users pick Vet, Grooming, Dog Training or Pet Daycare, a date
  and a time, see which times are taken, and view or cancel their own appointments.
- **Confirmation email:** the booking form asks for an email address, and a Greek or English HTML email with
  the service, date, time and a message from Luna is sent in the background through [Resend](https://resend.com).
  If it cannot be delivered, the page shows a preview of the email instead.
- **Step-by-step booking:** four service cards with animated pixel-art icons first, then the date, then the free times.
- **Demo appointments:** when there are no bookings at all, the server creates six for the next working
  days, so the calendar is not empty. `SEED_DEMO=0` turns this off.
- **Look:** pixel-art sky and grass on the home page and in the game, a warm cream background elsewhere, white cards with soft shadows, coral and green accents.
- **Admin page:** the administrator sees every appointment and can delete appointments and scores.
- **Statistics and export:** live cards for users, appointments, the most popular service and the highest game
  score, and a button that downloads every appointment as a CSV file (`;` separated in Greek, so Excel opens it
  in columns).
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
  accounts, bookings, scores, weather and chat need the server.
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

They cover login, booking, the Sunday rule, the food calculator, the chat rate limit, the weather cache and
the admin statistics and CSV. They use a temporary database and never call an outside service.

## Docker (production)

```sh
docker build -t luna .
docker run -d --name luna -p 8000:8000 -v luna-data:/data \
  -e SECRET_KEY=<long random text> -e ADMIN_PASSWORD=<your password> luna
```

- The container does not start without `SECRET_KEY` and `ADMIN_PASSWORD`. Add `-e GEMINI_API_KEY=...` and
  `-e RESEND_API_KEY=...` for the chat and the emails, or pass `--env-file` with a file of your own.
- The database is in the `/data` volume, demo appointments are off, and it runs as an ordinary user.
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
  users.py            Users table, password hashing, JWT
  auth.py             Sign up / log in router
  bookings.py         Appointments router and rules
  seed.py             Demo appointments
  email_service.py    Confirmation emails (Resend)
  analytics.py        Admin statistics and CSV export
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
  bookings.html       Appointments
  admin.html          Administrator page
  privacy.html        Privacy policy and account deletion
  css/                theme (colours), style, game, lang, account, pages, booking, service-icons, date-field, admin, weather, chat, calculator, email, space-theme, breathing, analytics, tour, pet, touch-controls, frogger, game-picker, responsive, footer, game-fullscreen
  js/
    main.js           Luna's dialogue and choice buttons
    i18n.js           Language switching
    api.js            Requests to the server
    account.js        Account links, current user
    login.js          Log in / sign up form
    bookings.js       Appointments page
    admin.js          Administrator page
    service-icons.js  Animated SVG icons of the services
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
    email-confirmation.js  Email field and confirmation card
    strings/          Texts in both languages (home, game, account, booking, admin, weather, chat, calculator, email, theme, space-invaders, facts, analytics, tour, pet, touch-controls, frogger, game-picker, privacy)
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
| `SEED_DEMO` | `0` disables the demo appointments |
| `DATABASE_URL` | Another database, such as PostgreSQL on Neon: `postgresql://...` (environment variable only) |
| `WEATHER_API_KEY` | [WeatherAPI.com key](https://www.weatherapi.com/my/) for the weather panel. Without it the weather is off. |
| `GEMINI_API_KEY` | [Google Gemini key](https://aistudio.google.com/apikey) for the AI chat. Without it the chat is off. |
| `GEMINI_MODEL` | Gemini model, `gemini-3.5-flash-lite` by default |
| `RESEND_API_KEY` | [Resend key](https://resend.com/api-keys) for confirmation emails. Without it they are only previewed. |
| `EMAIL_FROM` | Sender, `Luna <onboarding@resend.dev>` by default. That one only delivers to your own Resend address; to email anyone, verify a domain in Resend and use an address on it. |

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

## Booking rules

- Shown durations: vet 45 minutes, grooming and training 60; for daycare you pick the drop-off time.
- Start times every hour from 09:00 to 18:00.
- No Sundays, no past dates or times, at most 90 days ahead.
- One booking per service, date and time. The database enforces this.
- Users cancel only their own upcoming appointments.
- The email address is used for the confirmation and not stored. An account can send 5 emails an hour; after
  that bookings still work and the email is only previewed. Cancelling sends no email.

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
| `POST` | `/api/chat` | anyone | `{"question"}` (2-300 characters), returns `{"answer"}` |
| `POST` | `/api/calculator` | anyone | `{"weight", "age", "activity"}`, returns calories, food and water |
| `GET`, `PUT` | `/api/calculator/profile` | user | Read or save own dog: `{"name", "weight", "age", "activity"}` |
| `GET` | `/api/bookings/slots?service=&day=` | user | Free, booked and past times |
| `GET`, `POST` | `/api/bookings` | user | List own, or book `{"service", "day", "hour"}`, plus optional `"email"`, `"lang"` |
| `GET` | `/api/email/{id}` | user | What happened to own confirmation email: `sending`, `sent` or `preview` |
| `DELETE` | `/api/bookings/{id}` | user | Cancel own |
| `GET`, `POST` | `/api/space-scores` | anyone | Like `/api/scores`, for Space Invaders |
| `DELETE` | `/api/admin/space-scores/{id}` | admin | Delete a Space Invaders score |
| `GET`, `POST` | `/api/frogger-scores` | anyone | Like `/api/scores`, for Luna Frogger |
| `DELETE` | `/api/admin/frogger-scores/{id}` | admin | Delete a Luna Frogger score |
| `GET` | `/api/admin/bookings` | admin | All appointments |
| `DELETE` | `/api/admin/bookings/{id}`, `/api/admin/scores/{id}` | admin | Delete |
| `GET` | `/api/admin/stats` | admin | Totals, most popular service, highest score |
| `GET` | `/api/admin/bookings.csv?lang=` | admin | All appointments as CSV (`el` or `en`) |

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

- With a verified domain, any account can send a confirmation to any address. The address is not verified.
  Email addresses and booking details are passed to Resend.
- Set `SEED_DEMO=0` and delete the demo appointments (user `demo#`).
- Change the admin password and serve the site over HTTPS.
- There is no limit on login attempts, sign-ups, bookings per user, score submissions or weather requests.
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
