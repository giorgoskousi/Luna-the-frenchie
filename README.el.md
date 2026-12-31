[English](README.md) | **Ελληνικά**

# Luna Pet Care & Games

Μια εφαρμογή κινητού με μασκότ τη Luna, ένα γαλλικό μπουλντόγκ, και το API πίσω της. Το repository έχει και τα δύο:

- `mobile-app/`: η εφαρμογή, σε Godot 4.8 (GDScript), για Android κινητά και tablets.
- `backend/`: καθαρός API server σε Python (FastAPI), στο Render, στη διεύθυνση `https://naughtyluna.com`.

Δεν υπάρχει website: ο server απαντάει μόνο κάτω από το `/api/`.

## Η εφαρμογή

- **Αρχική:** η Luna σε καλωσορίζει με συννεφάκι, κάνει σύντομη ξενάγηση και οδηγεί στις πέντε ενότητες.
- **Παιχνίδια:** «Τρέξε, Luna!», «Luna Frogger», «Space Luna: Εισβολείς», «Luna Catch!» και «Luna Memory», το καθένα
  με online Top 10 και τοπικά ρεκόρ.
- **Ημερολόγιο και υπενθυμίσεις:** μένουν στο κινητό. Στο Android έρχονται ως ειδοποιήσεις, και με κλειστή την
  εφαρμογή· μια υπενθύμιση μπορεί να αντιγραφεί και στο ημερολόγιο του κινητού. Τα γενέθλια της Luna,
  14 Αυγούστου, υπάρχουν σε όλους.
- **Widgets αρχικής οθόνης (Android, 4×2):** το «Luna & Ώρα» δείχνει ρολόι, ημερομηνία και τη σημερινή υπενθύμιση ή
  μια χαρούμενη ατάκα. Το «Luna & Καιρός» δείχνει τον καιρό της τελευταίας πόλης που αναζητήθηκε στην εφαρμογή
  (αρχικά Αθήνα) και τη σημερινή υπενθύμιση. Με άγγιγμα ανοίγει η εφαρμογή.
- **Υπολογιστής τροφής:** ημερήσιες θερμίδες, ξηρά τροφή και νερό, με υπολογισμό στο κινητό.
- **Καιρός** και **«Ρώτα τη Luna (AI)»:** μέσω του API.
- **Σύνδεση:** για λογαριασμούς που υπάρχουν ήδη. Η εφαρμογή δεν έχει ακόμα οθόνη εγγραφής ή διαγραφής
  λογαριασμού· το API προσφέρει και τα δύο.
- **Ελληνικά και αγγλικά**, θέματα **Ρετρό / Διάστημα**, κάθετη και οριζόντια θέση.

Ρυθμίσεις, ρεκόρ, σκύλος και ημερολόγιο δουλεύουν χωρίς σύνδεση και μένουν στο κινητό (`user://save_data.json`).
Ο καιρός, το chat, η σύνδεση και το online Top 10 θέλουν τον server.

## Πώς τρέχει η εφαρμογή

1. Εγκατάστησε το [Godot 4.8](https://godotengine.org/download).
2. Στον project manager κάνε import το `mobile-app/project.godot`.
3. Πάτησε `F5`.

Η εφαρμογή μιλάει με το `https://naughtyluna.com`. Για τοπικό server άλλαξε το `base_url` στο
`mobile-app/scripts/api_client.gd` (μόνο για δοκιμές). Για Android, πρόσθεσε στο Godot ένα Android export preset
(Project → Export) με ενεργό το **Use Gradle Build**, αφού πρώτα κάνεις Project → Install Android Build Template.
Χρειάζονται τα export templates και το Android SDK. Τα keystores δεν μπαίνουν στο git.

### Widgets και ειδοποιήσεις

Είναι native Kotlin στο `mobile-app/addons/luna_android/`. Το export plugin του αντιγράφει τον κώδικα στο build και
δηλώνει τους receivers, τα permissions και τη βιβλιοθήκη WorkManager, οπότε τίποτα στο `mobile-app/android/`
(παράγεται αυτόματα, εκτός git) δεν αλλάζει με το χέρι. Χωρίς **Use Gradle Build** το APK δεν έχει τίποτα από αυτά.

- Για να προσθέσεις widget: παρατεταμένο πάτημα στην αρχική οθόνη → Widgets → η εφαρμογή.
- Ο καιρός ανανεώνεται περίπου κάθε μισή ώρα· το Android μπορεί να τον καθυστερήσει για την μπαταρία. Μετά από 3 ώρες
  χωρίς απάντηση το widget δεν δείχνει πια τον παλιό καιρό.
- Η ημερομηνία στο ρολόι ακολουθεί τη γλώσσα του κινητού· τα υπόλοιπα κείμενα τη γλώσσα της εφαρμογής.
- Σε Android 13 και νεότερο η εφαρμογή ζητάει άδεια ειδοποιήσεων όταν υπάρχει υπενθύμιση.
- Το permission `USE_EXACT_ALARM` κάνει τις υπενθυμίσεις ακριβείς στην ώρα τους. Το Google Play το δέχεται μόνο σε
  εφαρμογές ξυπνητηριού και ημερολογίου· αν ο έλεγχος το απορρίψει, σβήσ' το από το `export_plugin.gd` (τότε οι
  υπενθυμίσεις μπορεί να αργούν λίγα λεπτά).

## Πώς τρέχει ο server

Χρειάζεται Python 3 (αναπτύχθηκε με 3.14). Οι εντολές είναι για Windows PowerShell, από τη ρίζα του repository.

Μόνο την πρώτη φορά:

```powershell
python -m venv .venv
.\.venv\Scripts\python -m pip install -r backend\requirements.txt
```

Εκκίνηση του server:

```powershell
.\.venv\Scripts\python -m uvicorn backend.main:app
```

Μετά άνοιξε το http://127.0.0.1:8000/api/health, ή το http://127.0.0.1:8000/docs για την τεκμηρίωση του API.
Σταματάει με `Ctrl+C`. Όσο δουλεύεις πάνω του, πρόσθεσε `--reload`.

Σε macOS ή Linux, βάλε `.venv/bin/python` στη θέση του `.\.venv\Scripts\python`.

## Τεστ

```powershell
.\.venv\Scripts\python -m pip install -r backend\requirements-dev.txt
.\.venv\Scripts\python -m pytest
```

Καλύπτουν τη σύνδεση, τις υπενθυμίσεις και τον ωριαίο έλεγχό τους, τον υπολογιστή τροφής, το όριο του chat, την cache
του καιρού και τα στατιστικά του διαχειριστή. Τρέχουν με προσωρινή βάση και δεν καλούν εξωτερικές υπηρεσίες.

## Docker (παραγωγή)

```sh
docker build -t luna .
docker run -d --name luna -p 8000:8000 -v luna-data:/data \
  -e SECRET_KEY=<μεγάλο τυχαίο κείμενο> -e ADMIN_PASSWORD=<ο κωδικός σου> luna
```

- Το container δεν ξεκινάει χωρίς `SECRET_KEY` και `ADMIN_PASSWORD`. Για το chat και τα email πρόσθεσε
  `-e GEMINI_API_KEY=...` και `-e RESEND_API_KEY=...`, ή δώσε δικό σου αρχείο με `--env-file`.
- Η βάση είναι στο volume `/data`, τρέχει ως απλός χρήστης.
- Βάλ' το πίσω από reverse proxy με HTTPS και όρισε στο `FORWARDED_ALLOW_IPS` τη διεύθυνση του proxy. Αλλιώς
  όλοι οι επισκέπτες μοιράζονται ένα όριο ερωτήσεων και το cookie σύνδεσης δεν σημειώνεται `Secure`.
- Ένα container με έναν worker: τα όρια και οι cache κρατιούνται στη μνήμη.

## Δομή φακέλων

```
backend/
  main.py             Η είσοδος της εφαρμογής· οι διαδρομές του API
  config.py           Ρυθμίσεις και μυστικό κλειδί
  database.py         Σύνδεση με τη βάση
  models.py           Ο πίνακας των σκορ
  scores.py           Router του leaderboard και έλεγχοι
  space_scores.py     Router και πίνακας του leaderboard του Space Invaders
  frogger_scores.py   Router και πίνακας του leaderboard του Luna Frogger
  catch_scores.py     Router και πίνακας του leaderboard του Luna Catch
  memory_scores.py    Router και πίνακας του leaderboard του Luna Memory
  users.py            Πίνακας χρηστών, hashing, JWT
  auth.py             Router εγγραφής / σύνδεσης
  reminders.py        Υπενθυμίσεις: πίνακας, κανόνες, API, αρχείο .ics
  notifications.py    Web Push, email (Resend) και ο ωριαίος έλεγχος
  generate_vapid.py   Δημιουργεί τα κλειδιά των ειδοποιήσεων
  drop_bookings.py    Migration: σβήνει τον πίνακα των παλιών ραντεβού
  analytics.py        Στατιστικά διαχειριστή
  admin.py            Router διαχειριστή
  weather.py          Router καιρού (καλεί το WeatherAPI.com)
  weather_places.py   Ελληνικά ονόματα τόπων
  account.py          Router διαγραφής λογαριασμού
  cors.py             Επιτρεπόμενες προελεύσεις
  chat.py             Router του AI chat (Gemini), system prompt και όριο ερωτήσεων
  calculator.py       Router του υπολογιστή τροφής και πίνακας αποθηκευμένων σκύλων
  requirements.txt    Βιβλιοθήκες Python
  requirements-dev.txt  Και όσες χρειάζονται τα τεστ
tests/                Αυτόματα τεστ (pytest)
Dockerfile            Image του API για παραγωγή
mobile-app/
  project.godot       Το project του Godot
  scenes/             Μία σκηνή ανά οθόνη και παιχνίδι
  scripts/            GDScript· μόνο το api_client.gd μιλάει με τον server
  assets/             Οι εικόνες της Luna
  addons/luna_android/  Widgets και ειδοποιήσεις Android (Kotlin) και το export plugin τους
  CLAUDE.md           Κανόνες για τον AI βοηθό στην εφαρμογή
CLAUDE.md             Μόνιμοι κανόνες για τον AI βοηθό
```

## Λογαριασμοί και ρυθμίσεις

Δεν υπάρχει προεπιλεγμένος κωδικός. Ο λογαριασμός διαχειριστή δημιουργείται στην εκκίνηση μόνο όταν έχει
οριστεί `ADMIN_PASSWORD`· χωρίς αυτό δεν υπάρχει διαχειριστής. Το όνομά του είναι το `ADMIN_USERNAME`
(3-12 χαρακτήρες), ή `admin` αν δεν οριστεί. Οι αλλαγές ισχύουν από την επόμενη εκκίνηση· αν αλλάξει το όνομα,
ο παλιός λογαριασμός γίνεται απλός. Κανείς δεν μπορεί να κάνει εγγραφή με αυτά τα ονόματα. Όνομα που ανήκει
ήδη σε απλό λογαριασμό δεν γίνεται διαχειριστής. Η αφαίρεση των ρυθμίσεων δεν σβήνει λογαριασμό που υπάρχει.

Οι ρυθμίσεις διαβάζονται από μεταβλητές περιβάλλοντος ή αρχείο `.env` (δες `.env.example`· δεν ανεβαίνει στο git):

| Όνομα | Τι κάνει |
|---|---|
| `SECRET_KEY` | Υπογράφει τα login tokens. Δημιουργείται και γράφεται στο `.env` την πρώτη φορά. |
| `ADMIN_USERNAME` | Όνομα του διαχειριστή, `admin` αν δεν οριστεί |
| `ADMIN_PASSWORD` | Κωδικός του διαχειριστή. Χωρίς αυτό, ο λογαριασμός δεν δημιουργείται. |
| `TIMEZONE` | Ζώνη ώρας της επιχείρησης, προεπιλογή `Europe/Athens` |
| `DATABASE_URL` | Άλλη βάση, π.χ. PostgreSQL στο Neon: `postgresql://...` (μόνο ως μεταβλητή περιβάλλοντος) |
| `WEATHER_API_KEY` | [Κλειδί WeatherAPI.com](https://www.weatherapi.com/my/) για τον καιρό. Χωρίς αυτό ο καιρός είναι ανενεργός. |
| `GEMINI_API_KEY` | [Κλειδί Google Gemini](https://aistudio.google.com/apikey) για το AI chat. Χωρίς αυτό το chat είναι κλειστό. |
| `GEMINI_MODEL` | Μοντέλο Gemini, προεπιλογή `gemini-3.5-flash-lite` |
| `RESEND_API_KEY` | [Κλειδί Resend](https://resend.com/api-keys) για τα email των υπενθυμίσεων. Χωρίς αυτό δεν στέλνονται. |
| `EMAIL_FROM` | Αποστολέας, προεπιλογή `Luna <onboarding@resend.dev>`. Αυτός παραδίδει μόνο στη δική σου διεύθυνση του Resend· για να στέλνεις σε οποιονδήποτε, επαλήθευσε domain στο Resend και βάλε διεύθυνση από αυτό. |
| `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY` | Κλειδιά των ειδοποιήσεων (δες «Ειδοποιήσεις») |
| `VAPID_EMAIL` | Email επικοινωνίας για τις υπηρεσίες push |
| `CRON_SECRET` | Προστατεύει τον ωριαίο έλεγχο |
| `SITE_URL` | Διεύθυνση του site για τους συνδέσμους στα email, `https://naughtyluna.com` αν δεν οριστεί |

Οι ρυθμίσεις διαβάζονται στην εκκίνηση, οπότε μετά από αλλαγή κάνε επανεκκίνηση του server.

## Υπολογιστής τροφής

Η ενέργεια ηρεμίας είναι `RER = 70 × κιλά^0.75` kcal και η ημερήσια ανάγκη `DER = RER × συντελεστής`:

| Ηλικία | Χαμηλή | Κανονική | Υψηλή |
|---|---|---|---|
| Κουτάβι | 2.0 | 2.5 | 3.0 |
| Ενήλικος | 1.4 | 1.6 | 2.0 |
| Ηλικιωμένος | 1.2 | 1.4 | 1.6 |

Η ξηρά τροφή υπολογίζεται με 350 kcal ανά 100 γρ. (στρογγυλοποίηση στα 5 γρ.). Το νερό είναι 1 ml ανά kcal,
μαζί με το νερό της τροφής (στρογγυλοποίηση στα 10 ml). Είναι εκτιμήσεις για υγιή σκύλο, όχι κτηνιατρική συμβουλή.

## Ειδοποιήσεις

1. Δημιούργησε τα κλειδιά (μία φορά· αν τα αλλάξεις, κάθε συσκευή πρέπει να ενεργοποιήσει ξανά τις ειδοποιήσεις):

   ```powershell
   .\.venv\Scripts\python -m backend.generate_vapid
   ```

2. Βάλε τις τρεις γραμμές που τυπώνει, και ένα `VAPID_EMAIL`, στο `.env` και στις μεταβλητές του server.
3. Ρύθμισε έναν εξωτερικό cron (π.χ. [cron-job.org](https://cron-job.org)) να καλεί **κάθε ώρα**
   `https://naughtyluna.com/api/reminders/run-notifications` με το header `Authorization: Bearer <CRON_SECRET>`.

Κάθε κλήση στέλνει τις σημερινές υπενθυμίσεις των οποίων η ώρα έφτασε (ώρα `TIMEZONE`, προεπιλογή
`Europe/Athens`) και δεν έχουν σταλεί φέτος. Αν δεν φτάσει τίποτα, ξαναδοκιμάζει στην επόμενη κλήση. Αν ο cron
δεν τρέξει καθόλου μέσα στη μέρα, η ειδοποίηση εκείνης της μέρας χάνεται.

Τα Web Push εξυπηρετούσαν το παλιό site· η εφαρμογή κινητού δεν τα χρησιμοποιεί.

## Κανόνες υπενθυμίσεων

- Τίτλος 1-80 χαρακτήρες, σημείωση έως 500, ώρα σε ολόκληρες ώρες, έως 200 υπενθυμίσεις ανά χρήστη.
- Παρελθούσα ημερομηνία επιτρέπεται μόνο με ετήσια επανάληψη. Η 29η Φεβρουαρίου γιορτάζεται στις 28 τα άλλα χρόνια.
- Έως 10 email υπενθυμίσεων την ημέρα ανά λογαριασμό και 3 μηνύματα επιβεβαίωσης την ώρα.

## API

| Μέθοδος | Διεύθυνση | Ποιος | Περιγραφή |
|---|---|---|---|
| `GET` | `/api/health` | όλοι | Έλεγχος ότι τρέχει |
| `POST` | `/api/auth/register`, `/api/auth/login` | όλοι | `{"username", "password"}` |
| `POST` | `/api/auth/logout` | όλοι | Αποσύνδεση |
| `GET` | `/api/auth/me` | όλοι | Τρέχων χρήστης ή `null` |
| `POST` | `/api/account/delete` | χρήστης | `{"password"}`, σβήνει τον δικό του λογαριασμό και τα δεδομένα του |
| `GET` | `/api/scores` | όλοι | Τα 10 καλύτερα σκορ |
| `POST` | `/api/scores` | όλοι | `{"score"}`, και `"name"` για επισκέπτες |
| `GET` | `/api/weather?city=` | όλοι | Θερμοκρασία, κατάσταση, και ονόματα τόπου και ουρανός στις δύο γλώσσες |
| `POST` | `/api/chat` | όλοι | `{"question"}` (2-300 χαρακτήρες) και προαιρετικά `"history"`: έως 6 προηγούμενα μηνύματα `{"role": "user"\|"assistant", "text"}`. Επιστρέφει `{"answer"}` |
| `POST` | `/api/calculator` | όλοι | `{"weight", "age", "activity"}`, επιστρέφει θερμίδες, τροφή και νερό |
| `GET`, `PUT` | `/api/calculator/profile` | χρήστης | Ανάγνωση ή αποθήκευση του σκύλου του: `{"name", "weight", "age", "activity"}` |
| `GET`, `POST` | `/api/reminders` | χρήστης | Λίστα ή νέα: `{"title", "category", "day", "hour", "note", "yearly"}` |
| `GET` | `/api/reminders/today` | χρήστης | Οι σημερινές |
| `DELETE` | `/api/reminders/{id}` | χρήστης | Διαγραφή δικής του |
| `GET` | `/api/reminders/{id}/ics?lang=` | χρήστης | Αρχείο ημερολογίου |
| `GET` | `/api/reminders/push-key` | όλοι | Δημόσιο κλειδί VAPID, ή `null` |
| `POST` | `/api/reminders/subscriptions`, `.../remove` | χρήστης | Συσκευή με ειδοποιήσεις: προσθήκη ή αφαίρεση |
| `GET`, `PUT` | `/api/reminders/email` | χρήστης | Email για υπενθυμίσεις |
| `POST` | `/api/reminders/email/confirm` | όλοι | `{"token"}` από τον σύνδεσμο του email |
| `GET`, `POST` | `/api/reminders/run-notifications` | cron | Στέλνει όσα ήρθε η ώρα τους |
| `GET`, `POST` | `/api/space-scores` | όλοι | Όπως το `/api/scores`, για το Space Invaders |
| `DELETE` | `/api/admin/space-scores/{id}` | admin | Διαγραφή σκορ του Space Invaders |
| `GET`, `POST` | `/api/frogger-scores` | όλοι | Όπως το `/api/scores`, για το Luna Frogger |
| `DELETE` | `/api/admin/frogger-scores/{id}` | admin | Διαγραφή σκορ του Luna Frogger |
| `GET`, `POST` | `/api/catch-scores` | όλοι | Όπως το `/api/scores`, για το Luna Catch |
| `DELETE` | `/api/admin/catch-scores/{id}` | admin | Διαγραφή σκορ του Luna Catch |
| `GET`, `POST` | `/api/memory-scores` | όλοι | Όπως το `/api/scores`, για το Luna Memory |
| `DELETE` | `/api/admin/memory-scores/{id}` | admin | Διαγραφή σκορ του Luna Memory |
| `DELETE` | `/api/admin/scores/{id}` | admin | Διαγραφή σκορ |
| `GET` | `/api/admin/stats` | admin | Σύνολα, δημοφιλέστερη κατηγορία, υψηλότερο σκορ |

Τα ονόματα έχουν 3-12 χαρακτήρες (γράμματα, αριθμούς, κενά και `. _ -`), οι κωδικοί 8-128 και τα σκορ είναι
ακέραιοι από 1 έως 50.000. Ο επισκέπτης δεν μπορεί να βάλει όνομα εγγεγραμμένου χρήστη.

Το endpoint του καιρού απαντάει `404 city_not_found` για άγνωστη πόλη, `422` για όνομα κάτω από 2 ή πάνω από 60
χαρακτήρες και `503 weather_unavailable` χωρίς κλειδί ή όταν το WeatherAPI.com δεν απαντάει. Ο καιρός μιας πόλης
ξαναχρησιμοποιείται για 15 λεπτά χωρίς νέα ερώτηση. Το WeatherAPI.com καταλαβαίνει μόνο λατινικούς χαρακτήρες,
γι' αυτό το `backend/weather_places.py` μεταφράζει τα γνωστά ελληνικά ονόματα και γράφει τα υπόλοιπα με λατινικά.

Browsers καλούν το API μόνο από `https://naughtyluna.com`, `https://www.naughtyluna.com` και
`http://127.0.0.1:8000` (`backend/cors.py`· για άλλο domain αλλάζεις τη λίστα εκεί).

Το chat δέχεται 5 ερωτήσεις το λεπτό ανά IP και ανά λογαριασμό (`429 rate_limited`, με `Retry-After`).
Απαντάει επίσης `429 quota_exceeded` όταν εξαντληθεί το όριο της Google για το κλειδί,
`503 chat_not_configured` χωρίς κλειδί, `503 chat_unavailable` όταν δεν απαντάει το Gemini και
`502 no_answer` για κενή απάντηση. Το όριο κρατιέται στη μνήμη, άρα μηδενίζεται με επανεκκίνηση.

Η βάση `backend/portfolio.db` δημιουργείται στην πρώτη εκκίνηση και δεν ανεβαίνει στο git.

## Πριν τη δημοσίευση

- Τα email των υπενθυμίσεων θέλουν επαληθευμένο domain στο Resend (`EMAIL_FROM`). Ο τίτλος και η σημείωση
  περνούν από το Resend.
  Σε παλιότερη βάση, ο πίνακας `bookings` με τα παλιά ραντεβού σβήνεται όταν ξεκινάει ο server.
- Άλλαξε τον κωδικό του admin και σέρβιρε το API με HTTPS.
- Δεν υπάρχει όριο σε προσπάθειες σύνδεσης, εγγραφές, υποβολές σκορ ή αιτήματα καιρού.
- Οι ερωτήσεις του chat στέλνονται στην Google. Στο δωρεάν πακέτο η Google μπορεί να τις χρησιμοποιεί για τη
  βελτίωση των προϊόντων της ([όροι](https://ai.google.dev/gemini-api/terms)).
- Το chat δεν έχει ημερήσιο συνολικό όριο, άρα πολλές διευθύνσεις μαζί μπορούν να εξαντλήσουν το κλειδί. Πίσω από
  reverse proxy, ρύθμισε το uvicorn να περνάει την IP του επισκέπτη, αλλιώς όλοι μοιράζονται ένα όριο.
- Ο περιορισμός θέματος είναι οδηγία προς το AI: καμιά φορά μπορεί να παρακαμφθεί, και οι απαντήσεις μπορεί να έχουν λάθη.
- Το WeatherAPI.com μπορεί να ζητάει σύνδεσμο «Powered by WeatherAPI.com», που τότε πρέπει να τον δείχνει η εφαρμογή· δες τους
  [όρους και τα όρια](https://www.weatherapi.com/terms.aspx) του πλάνου σου. Το endpoint δεν έχει δικό του όριο.
- Προς το παρόν δεν υπάρχει πολιτική απορρήτου ούτε σελίδα διαγραφής λογαριασμού (οι παλιές ήταν μέρος του site και
  υπάρχουν στο ιστορικό του git). Το Google Play ζητάει πολιτική απορρήτου, και τρόπο διαγραφής λογαριασμού αν η
  εφαρμογή δημιουργεί λογαριασμούς.
- Οι σύνδεσμοι του API υπενθυμίσεων (επιβεβαίωση email, ειδοποιήσεις push) δείχνουν στο `/calendar.html`, που δεν
  υπάρχει πια. Η εφαρμογή κρατάει το ημερολόγιο στο κινητό και δεν τους χρησιμοποιεί.
- Το σκορ υπολογίζεται στο κινητό, άρα κάποιος με τεχνικές γνώσεις μπορεί να στείλει ψεύτικο.
- Δεν υπάρχει φίλτρο για προσβλητικά ονόματα ούτε επαναφορά κωδικού.
- Η αποσύνδεση σβήνει το cookie, αλλά ένα αντιγραμμένο token ισχύει ως τη λήξη του.
