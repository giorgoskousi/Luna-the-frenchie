// Turning push notifications on and off for this device.
import { api } from "/js/api.js";

const OWNER_KEY = "push-user"; // who turned them on here

export const pushSupported = () =>
  "serviceWorker" in navigator && "PushManager" in window && "Notification" in window;

/** iPhones and iPads allow notifications only to an app on the home screen. */
export const needsInstall = () =>
  (/iPad|iPhone|iPod/.test(navigator.userAgent) || (navigator.maxTouchPoints > 1 && /Mac/.test(navigator.userAgent))) &&
  !window.matchMedia("(display-mode: standalone)").matches;

const bytes = (base64) =>
  Uint8Array.from(atob(base64.replaceAll("-", "+").replaceAll("_", "/")), (c) => c.charCodeAt(0));

async function subscription() {
  const registration = await navigator.serviceWorker.getRegistration();
  return registration?.pushManager.getSubscription();
}

const save = (current) =>
  api("/api/reminders/subscriptions", {
    method: "POST",
    body: { ...current.toJSON(), lang: document.documentElement.lang },
  });

/** Whether this user has them on here. Also tells the server the current language. */
export async function isEnabled(username) {
  if (!pushSupported() || Notification.permission !== "granted") return false;
  if (localStorage.getItem(OWNER_KEY) !== username) return false;
  const current = await subscription();
  if (current) await save(current);
  return Boolean(current);
}

/** Call from a click. Returns false if the visitor says no. */
export async function enable(publicKey, username) {
  if ((await Notification.requestPermission()) !== "granted") return false;
  const registration = await navigator.serviceWorker.ready;
  // One left over from other keys would make subscribing fail.
  await (await registration.pushManager.getSubscription())?.unsubscribe();
  const current = await registration.pushManager.subscribe({
    userVisibleOnly: true,
    applicationServerKey: bytes(publicKey),
  });
  await save(current);
  localStorage.setItem(OWNER_KEY, username);
  return true;
}

export async function disable() {
  const current = await subscription();
  if (!current) return;
  await api("/api/reminders/subscriptions/remove", { method: "POST", body: { endpoint: current.endpoint } });
  await current.unsubscribe();
  localStorage.removeItem(OWNER_KEY);
}

/** On log out, so the next person at this device does not get these reminders. Never throws. */
export async function forgetDevice() {
  try {
    if (pushSupported()) await disable();
  } catch (error) {
    console.warn(error);
  }
}
