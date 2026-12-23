const menu = document.getElementById("menu");
menu.addEventListener("click", () => {
  const open = menu.getAttribute("aria-expanded") !== "true";
  menu.setAttribute("aria-expanded", open);
});

const filter = document.getElementById("filter");
if (filter) {
  const plain = (s) =>
    s.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase();
  filter.addEventListener("input", () => {
    const words = plain(filter.value).split(/\s+/).filter(Boolean);
    let shown = 0;
    document.querySelectorAll(".group").forEach((group) => {
      let n = 0;
      group.querySelectorAll(".entry").forEach((e) => {
        const text = plain(e.textContent);
        e.hidden = !words.every((w) => text.includes(w));
        if (!e.hidden) n += 1;
      });
      group.hidden = n === 0;
      shown += n;
    });
    document.getElementById("no-match").hidden = shown > 0;
  });
}
