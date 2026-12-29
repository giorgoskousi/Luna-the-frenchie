const locale = () => (document.documentElement.lang === "en" ? "en-GB" : "el-GR");

export const formatHour = (hour) => `${String(hour).padStart(2, "0")}:00`;

/** "2027-01-04" as a readable date in the current language. */
export function formatDay(iso) {
  return new Intl.DateTimeFormat(locale(), {
    weekday: "short",
    day: "numeric",
    month: "long",
    year: "numeric",
  }).format(new Date(`${iso}T12:00:00`));
}

/** A Date as "YYYY-MM-DD" in local time. */
export function isoDay(date) {
  const two = (number) => String(number).padStart(2, "0");
  return `${date.getFullYear()}-${two(date.getMonth() + 1)}-${two(date.getDate())}`;
}
