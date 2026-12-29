// Who is logged in, and the account links at the top of every page.
import { api } from "/js/api.js";
import { onLangChange, t } from "/js/i18n.js";
import { forgetDevice } from "/js/push.js";
import "/js/strings/account.js";

const nav = document.getElementById("account");

export async function currentUser() {
  try {
    return await api("/api/auth/me");
  } catch (error) {
    console.warn(error);
    return null;
  }
}

function link(href, key) {
  const element = document.createElement("a");
  element.href = href;
  element.textContent = t(key);
  return element;
}

let user = null;

function render() {
  const items = [];
  if (location.pathname !== "/" && location.pathname !== "/index.html") items.push(link("/", "nav.home"));
  if (user) {
    if (user.is_admin) items.push(link("/admin.html", "nav.admin"));
    const name = document.createElement("span");
    name.textContent = user.username;
    const logout = document.createElement("button");
    logout.type = "button";
    logout.textContent = t("nav.logout");
    logout.addEventListener("click", async () => {
      await forgetDevice(); // needs the session, so first
      await api("/api/auth/logout", { method: "POST" });
      location.reload();
    });
    items.push(name, logout);
  } else if (location.pathname !== "/login.html") {
    items.push(link("/login.html", "nav.login"));
  }
  nav.replaceChildren(...items);
}

export const userReady = currentUser().then((found) => {
  user = found;
  render();
  return user;
});
onLangChange(render);
