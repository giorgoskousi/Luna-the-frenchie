import { userReady } from "/js/account.js";
import { api } from "/js/api.js";
import { onLangChange, t } from "/js/i18n.js";

const NEXT_PAGES = ["/calendar.html", "/admin.html", "/privacy.html"]; // never redirect anywhere else

const form = document.getElementById("auth-form");
const username = document.getElementById("username");
const password = document.getElementById("password");
const submit = document.getElementById("auth-submit");
const message = document.getElementById("auth-message");
const modeButtons = document.querySelectorAll("[data-mode]");

let mode = "login";
let messageKey = "";

function render() {
  submit.textContent = t(`auth.${mode}`);
  message.textContent = messageKey ? t(messageKey) : "";
  password.autocomplete = mode === "login" ? "current-password" : "new-password";
  for (const button of modeButtons) {
    button.setAttribute("aria-pressed", String(button.dataset.mode === mode));
  }
}

function show(key) {
  messageKey = key;
  render();
}

for (const button of modeButtons) {
  button.addEventListener("click", () => {
    mode = button.dataset.mode;
    show("");
  });
}

function goNext(user) {
  const next = new URLSearchParams(location.search).get("next");
  location.assign(NEXT_PAGES.includes(next) ? next : user.is_admin ? "/admin.html" : "/");
}

function problem() {
  const length = [...username.value.trim()].length;
  if (!length || !password.value) return "auth.missing";
  if (mode === "register" && (length < 3 || length > 12)) return "auth.usernameRule";
  if (mode === "register" && password.value.length < 8) return "auth.passwordRule";
  return "";
}

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  show(problem());
  if (messageKey) return;

  submit.disabled = true;
  try {
    goNext(
      await api(`/api/auth/${mode}`, {
        method: "POST",
        body: { username: username.value, password: password.value },
      }),
    );
  } catch (error) {
    if (error.code === "bad_credentials") show("auth.badCredentials");
    else if (error.code === "username_taken") show("auth.taken");
    else if (error.status === 422) show("auth.usernameRule");
    else show("error.generic");
    submit.disabled = false;
  }
});

onLangChange(render);
render();

userReady.then((user) => {
  if (user) show("auth.already");
});
