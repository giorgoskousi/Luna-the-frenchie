// What Luna says first on the home page: today's reminders, and her birthday.
import { api } from "/js/api.js";
import { formatHour } from "/js/dates.js";
import { t } from "/js/i18n.js";
import "/js/strings/reminders.js";

const CONFETTI = 40;

/** Whether it is 14 August in Greece. */
const isLunasBirthday = () =>
  new Intl.DateTimeFormat("en-GB", { timeZone: "Europe/Athens", day: "numeric", month: "numeric" }).format(new Date()) ===
  "14/08";

function celebrate() {
  const party = document.createElement("div");
  party.className = "celebration";
  party.setAttribute("aria-hidden", "true");
  const cake = document.createElement("span");
  cake.className = "celebration-cake";
  cake.textContent = "🎂";
  party.append(cake);
  for (let i = 0; i < CONFETTI; i += 1) {
    const piece = document.createElement("i");
    piece.style.left = `${(i * 37) % 100}%`;
    piece.style.animationDelay = `${(i % 10) * -0.45}s`;
    party.append(piece);
  }
  document.querySelector(".scene").append(party);
}

/** `[key, params]` for Luna's bubble, or null when today is an ordinary day. */
export async function openingLine(user) {
  const birthday = isLunasBirthday();
  if (birthday) celebrate();

  let reminders = [];
  if (user) {
    try {
      reminders = (await api("/api/reminders/today")).filter((reminder) => !reminder.builtin);
    } catch (error) {
      console.warn(error);
    }
  }
  if (!reminders.length) return birthday ? ["luna.birthday"] : null;

  // A function, so a language change translates the line again.
  const params = () => ({
    items: reminders.map((r) => `${r.title} (${t(`category.${r.category}`)}, ${formatHour(r.hour)})`).join(", "),
  });
  return [birthday ? "luna.birthdayToday" : "luna.today", params];
}
