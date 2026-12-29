import { addStrings } from "/js/i18n.js";

// What Luna says when she is petted, [Greek, English].
const LINES = [
  ["Γαβ! Μ' αρέσουν τα χάδια στην κοιλίτσα!", "Woof! I love belly rubs!"],
  ["Μήπως έφερες καμία μπάλα;", "Did you happen to bring a ball?"],
  ["Γαβ-γαβ! Έτοιμη για παιχνίδι!", "Woof-woof! Ready to play!"],
  ["Χιχι, με γαργαλάς!", "Hee-hee, that tickles!"],
  ["Λίγο πιο πίσω από το αυτί... α, εκεί ακριβώς!", "A bit behind the ear... oh, right there!"],
  ["Μυρίζω λιχουδιά ή είναι η ιδέα μου;", "Do I smell a treat, or is it just me?"],
  ["Η ουρίτσα μου κουνιέται σαν τρελή!", "My little tail is wagging like crazy!"],
  ["Κι άλλο χάδι! Δεν χορταίνω ποτέ.", "More pats! I can never get enough."],
  ["Είσαι ο αγαπημένος μου επισκέπτης. Μην το πεις πουθενά!", "You're my favourite visitor. Don't tell anyone!"],
  ["Πρώτα το φαγητό, μετά η βόλτα. Συμφωνούμε;", "Food first, then walkies. Deal?"],
];

export const PET_LINES = LINES.length;

addStrings({
  "mascot.pet": [
    "Χάιδεψε τη Luna, τη μασκότ του site, ένα μαύρο γαλλικό μπουλντόγκ",
    "Pet Luna, the site's mascot, a black French bulldog",
  ],
  ...Object.fromEntries(LINES.map((pair, index) => [`luna.pet.${index}`, pair])),
});
