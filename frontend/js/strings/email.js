import { addStrings } from "/js/i18n.js";

addStrings({
  "email.label": ["Το email σου (για την επιβεβαίωση)", "Your email (for the confirmation)"],
  "email.invalid": ["Γράψε ένα σωστό email.", "Enter a valid email address."],

  "email.sending": ["Στέλνω το email επιβεβαίωσης...", "Sending the confirmation email..."],
  "email.sent": ["Στείλαμε email επιβεβαίωσης στο {address}.", "A confirmation email was sent to {address}."],
  "email.unknown": [
    "Δεν ξέρω αν έφτασε το email. Το ραντεβού σου είναι κανονικά κλεισμένο.",
    "I can't tell whether the email went out. Your appointment is booked all the same.",
  ],

  "email.preview.title": ["Προεπισκόπηση Email που στάλθηκε", "Preview of the Email that was sent"],
  "email.preview.restricted": [
    "Δεν παραδόθηκε στο {address}: η δωρεάν υπηρεσία στέλνει μόνο στον διαχειριστή του site. Έτσι θα ήταν το email.",
    "Not delivered to {address}: the free email plan only sends to the site's owner. This is what it would look like.",
  ],
  "email.preview.not_configured": [
    "Δεν στάλθηκε: το email δεν έχει ρυθμιστεί στο site. Έτσι θα ήταν.",
    "Not sent: email isn't set up on this site. This is what it would look like.",
  ],
  "email.preview.limit": [
    "Δεν στάλθηκε: έφτασες το όριο email για αυτή την ώρα. Έτσι θα ήταν.",
    "Not sent: you've reached the email limit for this hour. This is what it would look like.",
  ],
  "email.preview.failed": [
    "Δεν στάλθηκε στο {address}. Έτσι θα ήταν το email.",
    "It couldn't be sent to {address}. This is what it would look like.",
  ],
  "email.preview.subject": ["Θέμα: {subject}", "Subject: {subject}"],
});
