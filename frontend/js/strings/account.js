import { addStrings } from "/js/i18n.js";

addStrings({
  "nav.label": ["Λογαριασμός", "Account"],
  "nav.home": ["Αρχική", "Home"],
  "nav.login": ["Σύνδεση", "Log in"],
  "nav.logout": ["Αποσύνδεση", "Log out"],
  "nav.admin": ["Διαχείριση", "Admin"],
  "error.generic": ["Κάτι πήγε στραβά. Δοκίμασε ξανά.", "Something went wrong. Please try again."],
  "auth.title": ["Ο λογαριασμός σου", "Your account"],
  "auth.login": ["Σύνδεση", "Log in"],
  "auth.register": ["Εγγραφή", "Sign up"],
  "auth.username": ["Όνομα χρήστη", "Username"],
  "auth.password": ["Κωδικός", "Password"],
  "auth.hint": [
    "Για εγγραφή: όνομα 3-12 χαρακτήρες, κωδικός τουλάχιστον 8.",
    "To sign up: username 3-12 characters, password at least 8.",
  ],
  "auth.missing": ["Συμπλήρωσε όνομα και κωδικό.", "Enter a username and password."],
  "auth.usernameRule": [
    "Όνομα 3-12 χαρακτήρες: γράμματα, αριθμοί, κενά και . _ -",
    "Username: 3-12 letters, numbers, spaces and . _ -",
  ],
  "auth.passwordRule": ["Ο κωδικός θέλει τουλάχιστον 8 χαρακτήρες.", "The password needs at least 8 characters."],
  "auth.badCredentials": ["Λάθος όνομα ή κωδικός.", "Wrong username or password."],
  "auth.taken": ["Το όνομα χρησιμοποιείται ήδη.", "That username is taken."],
  "auth.already": ["Έχεις ήδη συνδεθεί.", "You're already logged in."],
});
