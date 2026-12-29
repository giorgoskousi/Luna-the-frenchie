// The footer's "Delete Account" link is only for someone who is logged in.
import { userReady } from "/js/account.js";
import "/js/strings/privacy.js";

userReady.then((user) => {
  document.getElementById("footer-delete").hidden = !user || user.is_admin;
});
