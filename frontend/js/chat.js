import { api } from "/js/api.js";
import "/js/strings/chat.js";

// The server takes this many earlier messages, so that follow-up questions make sense.
const HISTORY_MAX = 6;

const ERROR_LINES = {
  rate_limited: "rateLimited",
  quota_exceeded: "quota",
  no_answer: "noAnswer",
  chat_not_configured: "notConfigured",
};

/** Sets up the question panel. `say(key, params)` puts a line in Luna's bubble. */
export function initChat(say) {
  const button = document.querySelector('[data-topic="chat"]');
  const panel = document.getElementById("chat");
  const form = document.getElementById("chat-form");
  const input = document.getElementById("chat-question");
  const submit = form.querySelector('[type="submit"]');
  const bubble = document.getElementById("bubble");

  let latestRequest = 0;
  let history = []; // kept until the page is closed, never saved

  function setOpen(open) {
    panel.hidden = !open;
    button.setAttribute("aria-expanded", String(open));
  }

  function reply(key, params) {
    submit.disabled = false;
    say(key, params);
    bubble.scrollIntoView({ block: "nearest" }); // on phones it is above the panel
  }

  async function ask(question) {
    if (question.length < 2) {
      reply("luna.chat.invalid");
      return;
    }
    const request = ++latestRequest;
    reply("luna.chat.thinking");
    submit.disabled = true; // one question at a time

    try {
      const { answer } = await api("/api/chat", { method: "POST", body: { question, history } });
      if (request !== latestRequest) return; // the visitor has moved on
      history.push({ role: "user", text: question }, { role: "assistant", text: answer });
      history = history.slice(-HISTORY_MAX);
      input.value = "";
      reply("luna.chat.answer", () => ({ answer }));
    } catch (error) {
      if (request !== latestRequest) return;
      console.error(error);
      const line = ERROR_LINES[error.code] ?? (error.status === 422 ? "invalid" : "error");
      reply(`luna.chat.${line}`);
    }
  }

  form.addEventListener("submit", (event) => {
    event.preventDefault();
    if (!submit.disabled) ask(input.value.trim());
  });

  return {
    open() {
      latestRequest += 1;
      submit.disabled = false;
      setOpen(true);
      say("luna.chat.ask");
      input.focus({ preventScroll: true });
      panel.scrollIntoView({ block: "nearest" });
    },
    close() {
      latestRequest += 1; // an answer still on its way is ignored
      submit.disabled = false;
      setOpen(false);
    },
  };
}
