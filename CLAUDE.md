# Κανόνες του project

Portfolio με μασκότ τη Luna. Back-end σε FastAPI + SQLAlchemy/SQLite, front-end σε καθαρό
HTML/CSS/JavaScript (χωρίς framework και χωρίς build step), ώστε να μένει ελαφρύ.

## Μόνιμοι κανόνες για κάθε νέο χαρακτηριστικό

1. **Ξεχωριστό αρχείο.** Κάθε νέο χαρακτηριστικό μπαίνει σε δικά του αρχεία, όχι μέσα σε υπάρχοντα.
   - Back-end: δικός του `APIRouter` σε `backend/<feature>.py`, με `include_router` στο `backend/main.py`
     (πάνω από το `app.mount`).
   - Front-end: `frontend/js/<feature>.js`, `frontend/css/<feature>.css`, `frontend/js/strings/<feature>.js`.
   - Στα υπάρχοντα αρχεία μπαίνει μόνο ό,τι χρειάζεται για τη σύνδεση.
2. **Πάντα δίγλωσσο (GR/EN).** Κανένα κείμενο για τον χρήστη δεν γράφεται σκέτο στη JavaScript.
   - Κάθε κείμενο μπαίνει με `addStrings` ως `"κλειδί": ["Ελληνικά", "English"]`.
   - Στην HTML: `data-i18n`, `data-i18n-aria-label`, `data-i18n-content` (το ελληνικό κείμενο μένει και στην HTML).
   - Στη JavaScript: `t("κλειδί")`, και `onLangChange` για να ξαναγραφτεί ό,τι φαίνεται ήδη στην οθόνη.
   - Κάθε νέα σελίδα έχει το κουμπί GR/EN πάνω δεξιά και φορτώνει τα `i18n.js` και `lang.css`.
   - Ο server δεν στέλνει κείμενα προς εμφάνιση· ο front-end διαλέγει μήνυμα από τον κωδικό απάντησης.
3. **Τεκμηρίωση.** Μετά από κάθε προσθήκη ή αλλαγή συμπεριφοράς, ενημερώνονται **και** το `README.md`
   (αγγλικά) **και** το `README.el.md` (ελληνικά), χωρίς να χρειαστεί να ζητηθεί.

## Εξοικονόμηση tokens

- **ΜΗΝ** ανοίγεις ποτέ headless browser και **ΜΗΝ** τραβάς screenshots αυτόματα.
- Τις αλλαγές στην εμφάνιση τις ελέγχω εγώ στον δικό μου browser.
- Έλεγχο σε browser κάνεις μόνο αν δεν μπορώ να λύσω κάποιο πρόβλημα και σου το ζητήσω ρητά.

## Συμβάσεις

- Εκκίνηση: `.\.venv\Scripts\python -m uvicorn backend.main:app`
- Νέα βιβλιοθήκη Python: μπαίνει με την έκδοσή της στο `backend/requirements.txt`.
- Χρώματα, σκιές και γωνίες: μόνο από τις μεταβλητές του `frontend/css/theme.css`, που φορτώνεται πρώτο.
- Δεδομένα από χρήστες ελέγχονται στον server και εμφανίζονται με `textContent`, ποτέ με `innerHTML`.
- Μυστικά μόνο σε `.env`, που δεν ανεβαίνει στο git. Νέα ρύθμιση: μέσω `backend/config.py`, και στο `.env.example`.
- Ο πίνακας ενός νέου χαρακτηριστικού ορίζεται στο αρχείο του. Η `create_all` δεν αλλάζει υπάρχοντες πίνακες,
  οπότε νέα στήλη σε υπάρχοντα πίνακα θέλει migration.
- Προστατευμένα endpoints: `CurrentUser` ή `require_admin` από το `backend/users.py`.
- Δοκιμές με προσωρινή βάση (μεταβλητές `DATABASE_URL` και `SECRET_KEY`), ποτέ πάνω στη `backend/portfolio.db`.
