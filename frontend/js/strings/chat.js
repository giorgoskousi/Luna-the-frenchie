import { addStrings } from "/js/i18n.js";

addStrings({
  "choices.chat": ["Ρώτα τη Luna (AI)", "Ask Luna (AI)"],

  "chat.label": ["Η ερώτησή σου για ζώα", "Your question about animals"],
  "chat.submit": ["Ρώτα", "Ask"],
  "chat.note": [
    "Απαντάει AI (Google Gemini) και μπορεί να κάνει λάθος. Μη γράφεις προσωπικά στοιχεία.",
    "Answered by AI (Google Gemini), which can be wrong. Don't type personal details.",
  ],

  "luna.chat.ask": [
    "Γαβ! Ρώτα με για σκύλους, γάτες και όλα τα ζώα!",
    "Woof! Ask me about dogs, cats and all animals!",
  ],
  "luna.chat.thinking": ["Χμμ... για να σκεφτώ!", "Hmm... let me think!"],
  // Gemini's answer, already in the language of the question.
  "luna.chat.answer": ["{answer}", "{answer}"],

  "luna.chat.invalid": [
    "Γράψε μου μια ερώτηση, έως 300 χαρακτήρες!",
    "Type me a question, up to 300 characters!",
  ],
  "luna.chat.rateLimited": [
    "Ουφ, πολλές ερωτήσεις! Περίμενε ένα λεπτάκι και ξαναρώτα με.",
    "Phew, so many questions! Wait a minute and ask me again.",
  ],
  "luna.chat.quota": [
    "Κουράστηκα για τώρα! Δοκίμασε ξανά αργότερα.",
    "I'm worn out for now! Try again later.",
  ],
  "luna.chat.noAnswer": [
    "Σε αυτό δεν έχω απάντηση. Ρώτα με κάτι άλλο για τα ζώα!",
    "I have no answer for that one. Ask me something else about animals!",
  ],
  "luna.chat.notConfigured": [
    "Το AI μου δεν έχει ρυθμιστεί ακόμα. Πες το στον ιδιοκτήτη του site!",
    "My AI isn't set up yet. Tell the site's owner!",
  ],
  "luna.chat.error": [
    "Ωχ, δεν μπόρεσα να σκεφτώ απάντηση. Δοκίμασε σε λίγο!",
    "Uh-oh, I couldn't come up with an answer. Try again soon!",
  ],
});
