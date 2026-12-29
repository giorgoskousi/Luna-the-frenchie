// Shows date inputs as dd-mm-yyyy, whatever format the browser's own language would use.
for (const input of document.querySelectorAll(".date-field input[type=date]")) {
  const field = input.parentElement;
  const text = field.querySelector(".date-text");

  const render = () => {
    const [year, month, day] = input.value.split("-");
    text.textContent = input.value ? `${day}-${month}-${year}` : "dd-mm-yyyy";
    text.classList.toggle("is-empty", !input.value);
  };
  const stopTyping = () => {
    field.classList.remove("is-typing");
    render();
  };

  input.addEventListener("click", () => {
    try {
      input.showPicker(); // a click anywhere opens the calendar
    } catch {
      // Not supported: the browser's calendar button still works.
    }
  });
  // Typing by hand needs the browser's own day / month / year boxes.
  input.addEventListener("keydown", (event) => {
    if (!["Tab", "Shift", "Enter", "Escape", " "].includes(event.key)) field.classList.add("is-typing");
  });
  input.addEventListener("input", render);
  input.addEventListener("change", render);
  input.addEventListener("blur", stopTyping);
  render();
}
