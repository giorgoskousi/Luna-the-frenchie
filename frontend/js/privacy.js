// The account deletion form of the privacy page.
import { userReady } from "/js/account.js";
import { api } from "/js/api.js";
import { onLangChange, t } from "/js/i18n.js";
import "/js/strings/privacy.js";

const byId = (id) => document.getElementById(id);
const form = byId("delete-form");
const password = byId("delete-password");
const submit = byId("delete-submit");
const message = byId("delete-message");

let messageKey = "";

function show(key) {
  messageKey = key;
  message.textContent = key ? t(key) : "";
}

onLangChange(() => show(messageKey));

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  show(password.value ? "" : "delete.missing");
  if (messageKey || !confirm(t("delete.confirm"))) return;

  submit.disabled = true;
  try {
    await api("/api/account/delete", { method: "POST", body: { password: password.value } });
    form.hidden = true;
    byId("account").replaceChildren(); // the name and "Log out" no longer apply
    byId("footer-delete").hidden = true;
    show("delete.done");
  } catch (error) {
    if (error.code === "bad_password") show("delete.wrong");
    else if (error.code === "admin_account") show("delete.admin");
    else show("error.generic");
    submit.disabled = false;
  }
});

userReady.then((user) => {
  form.hidden = !user;
  byId("delete-guest").hidden = Boolean(user);
  // The section was not at its final height when the browser jumped to "#delete".
  if (location.hash === "#delete") byId("delete").scrollIntoView();
});
