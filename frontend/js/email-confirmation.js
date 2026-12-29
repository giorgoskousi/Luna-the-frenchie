// The email field of the booking form, and the card that says what happened to the email.
import { api } from "/js/api.js";
import { onLangChange, t } from "/js/i18n.js";
import "/js/strings/email.js";

const POLL_MS = 1000;
const POLLS = 20;

const byId = (id) => document.getElementById(id);
const input = byId("booking-email");
const card = byId("email-card");
const title = byId("email-title");
const note = byId("email-note");
const subject = byId("email-subject");
const frame = byId("email-frame");

let shown = null; // { address, status, reason, subject, html }
let latest = 0;

// The booking form reloads the free times on any change, which would drop the chosen hour.
input.addEventListener("change", (event) => event.stopPropagation());

/** The typed address, or null if it is not one. */
export function readEmail() {
  input.value = input.value.trim();
  if (input.value && input.checkValidity()) return input.value;
  input.focus();
  return null;
}

function render() {
  card.hidden = !shown;
  if (!shown) return;
  const preview = shown.status === "preview";
  title.hidden = subject.hidden = frame.hidden = !preview;
  if (preview) {
    title.textContent = t("email.preview.title");
    note.textContent = t(`email.preview.${shown.reason}`, { address: shown.address });
    subject.textContent = t("email.preview.subject", { subject: shown.subject });
  } else {
    note.textContent = t(`email.${shown.status}`, { address: shown.address });
  }
}

export async function showConfirmation(emailId, address) {
  const request = ++latest;
  shown = { address, status: "sending" };
  render();

  for (let poll = 0; poll < POLLS; poll += 1) {
    let result = null;
    try {
      result = await api(`/api/email/${encodeURIComponent(emailId)}`);
    } catch (error) {
      console.warn(error);
      if (error.status === 404 || error.status === 401) break;
    }
    if (request !== latest) return; // a newer booking has its own email
    if (result && result.status !== "sending") {
      shown = { address, ...result };
      // Sandboxed in the HTML: the email is shown, but nothing in it can run.
      if (result.status === "preview") frame.srcdoc = result.html;
      render();
      card.scrollIntoView({ block: "nearest" });
      return;
    }
    await new Promise((resolve) => setTimeout(resolve, POLL_MS));
  }
  if (request !== latest) return;
  shown = { address, status: "unknown" };
  render();
}

onLangChange(render);
