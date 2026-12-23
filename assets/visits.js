// Counts a visit and shows public totals. Used by the website and the book.
(() => {
  const name = document.currentScript.dataset.name;
  const source = "https://raw.githubusercontent.com/Nhancololo/" +
    "nhancololo.github.io/stats/visits.json";
  const pt = document.documentElement.lang.startsWith("pt");

  const send = () =>
    window.goatcounter.count({ path: "visit-" + name, event: true });
  const counter = document.querySelector("script[data-goatcounter]");
  if (window.goatcounter && window.goatcounter.count) send();
  else if (counter) counter.addEventListener("load", send);

  const add = (parent, tag, text) => {
    const el = parent.appendChild(document.createElement(tag));
    el.textContent = text;
    return el;
  };

  const box = document.createElement("details");
  box.className = "visits";
  const show = (data) => {
    const site = data[name];
    if (!site || !site.total) return;
    const lang = pt ? "pt" : "en";
    const number = new Intl.NumberFormat(lang);
    const region = new Intl.DisplayNames([lang], { type: "region" });
    const known = site.countries.filter((c) => /^[A-Z]{2}$/.test(c.id));
    const open = box.open;
    box.replaceChildren();
    const places = known.length === 1 ? (pt ? "país" : "country")
      : (pt ? "países" : "countries");
    add(box, "summary", number.format(site.total) +
      (pt ? " visitas de " : " visits from ") +
      number.format(known.length) + " " + places);
    const list = add(box, "ul", "");
    known.forEach((c) => add(list, "li",
      region.of(c.id) + ": " + number.format(c.count)));
    const when = new Date(data.updated).toLocaleString(lang);
    add(box, "p", (pt ? "Actualizado em " : "Updated ") + when);
    const parent = document.querySelector("footer .wrap") ||
      document.querySelector("main") || document.body;
    parent.appendChild(box);
  };

  const load = () =>
    fetch(source, { cache: "no-cache" })
      .then((r) => (r.ok ? r.json() : null))
      .then((data) => data && show(data))
      .catch(() => {});
  load();
  setInterval(load, 60000);
})();
