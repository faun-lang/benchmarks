// The main view. The build draws it once, as run time against the baseline
// over every program; this changes the text, classes and places of what is
// there as another language, measure, kind of work or order is picked.
const D = JSON.parse(document.getElementById("data").textContent);
const $ = (id) => document.getElementById(id);
const all = (selector, from = document) => [...from.querySelectorAll(selector)];
const L = Object.fromEntries(D.languages.map((l, i) => [l.id, i]));
const start = { measure: "time", against: D.baseline, work: "all", sort: "name", down: "" };
let state = { ...start };
let pinned = null;

// ---- figures
const kind = () => D.measures.find((m) => m.id === state.measure);
const spanned = (p, l, m = state.measure) => D.figures[m][p][l]; // median, least, greatest
const old = (p, l) => D.programs[p].old.includes(l);
const median = (p, l, m = state.measure) => spanned(p, l, m)?.[0] ?? null;
const gone = (p, l) => D.programs[p].gone.includes(l);
const ratio = (p, l, m = state.measure) => {
  const value = median(p, l, m), base = median(p, L[state.against], m);
  return value === null || !base ? null : value / base;
};
// Whether one language's samples and the baseline's overlap.
const close = (p, l) => {
  const [, low, high] = spanned(p, l), [, from, to] = spanned(p, L[state.against]);
  return low <= to && from <= high;
};
// A mean leaves out what bench.py leaves out, for the language or for the one
// it is compared with.
const counted = (p, l) => !gone(p, l) && !gone(p, L[state.against]);
const programs = (work = state.work) => D.programs.map((_, p) => p).filter((p) => work === "all" || D.programs[p].patterns.includes(work));
const mean = (l, work, m) => {
  const found = programs(work).filter((p) => counted(p, l)).map((p) => ratio(p, l, m)).filter((r) => r !== null);
  return found.length ? Math.exp(found.reduce((sum, r) => sum + Math.log(r), 0) / found.length) : null;
};

// ---- writing
const figures = (r) => (r === null ? "–" : r < 0.0095 ? `1/${Math.round(1 / r).toLocaleString("en")}` : r < 9.995 ? r.toFixed(2) : Math.round(r).toLocaleString("en"));
const three = (x) => (x >= 99.95 ? Math.round(x).toLocaleString("en") : x >= 9.995 ? x.toFixed(1) : x.toFixed(2));
const written = (value) => {
  const units = kind().units;
  const [unit, size] = units.findLast(([, size]) => value >= size) ?? units[0];
  return `${size === 1 ? value.toLocaleString("en") : three(value / size)} ${unit}`;
};
const shade = (r) => {
  const step = D.shades.filter((at) => Math.max(r, 1 / r) >= at).length;
  return step ? (r < 1 ? "b" : "w") + step : "";
};
const say = (element, text) => { if (element.textContent !== text) element.textContent = text; };

// ---- the scale of the strips, one for every kind of work, so that picking
// one moves no dot
let place;
function scale() {
  const every = programs("all").flatMap((p) => D.languages.map((_, l) => (counted(p, l) ? ratio(p, l) : null))).filter((r) => r !== null);
  const low = Math.log(Math.min(...every, 0.5) / 1.08), high = Math.log(Math.max(...every, 2) * 1.08);
  place = (r) => 100 * Math.min(1, Math.max(0, (Math.log(r) - low) / (high - low)));
  const ticks = [];
  for (let power = -4; power < 5; power++) for (const step of [1, 2, 5]) {
    const at = step * 10 ** power;
    if (Math.log(at) > low && Math.log(at) < high) ticks.push(at);
  }
  $("languages").style.setProperty("--grid", ticks.map((at) => `linear-gradient(${at === 1 ? "var(--muted), var(--muted)" : "var(--rule), var(--rule)"}) ${place(at).toFixed(2)}% 0 / 1px 100% no-repeat`).join(", "));
  // 1 is labelled first, then whatever stands clear of the labels there are.
  const width = $("axis").clientWidth, shown = [];
  const powers = (at) => (at === 1 ? 0 : Number.isInteger(Math.log10(at)) ? 1 : 2);
  for (const at of ticks.toSorted((a, b) => powers(a) - powers(b)))
    if (shown.every((other) => Math.abs(place(at) - place(other)) * width / 100 > 30)) shown.push(at);
  $("axis").replaceChildren(...shown.toSorted((a, b) => a - b).map((at) => {
    const label = document.createElement("span");
    label.style.left = `${place(at)}%`;
    label.textContent = Number(at.toPrecision(1));
    return label;
  }));
}

// ---- drawing
function draw() {
  scale();
  const base = D.languages[L[state.against]].name, work = D.kinds.find((k) => k.id === state.work), within = new Set(programs());
  for (const element of all("[data-base]")) say(element, base);
  say($("scope"), `${kind().name} against ${base}, over ${state.work === "all" ? `all ${within.size} programs` : `the ${within.size} ${work.name} programs`}`);
  say($("work-title"), kind().name);
  for (const button of all("[data-measure]")) button.setAttribute("aria-pressed", button.dataset.measure === state.measure);
  for (const button of all("[data-against]")) button.setAttribute("aria-pressed", button.dataset.against === state.against);
  for (const button of all("[data-work]")) {
    button.setAttribute("aria-pressed", button.dataset.work === state.work);
    button.closest("tr").classList.toggle("is-picked", button.dataset.work === state.work);
  }

  const rows = all("#languages tbody tr"), notes = [];
  for (const row of rows) {
    const l = L[row.dataset.language], own = mean(l);
    row.mean = own ?? Infinity;
    row.classList.toggle("baseline", row.dataset.language === state.against);
    for (const cell of all(".measure", row)) {
      say(cell, figures(mean(l, state.work, cell.dataset.of)));
      cell.classList.toggle("is-picked", cell.dataset.of === state.measure);
    }
    const track = row.querySelector(".track");
    track.classList.toggle("empty", own === null);
    let wins = 0, of = 0;
    all("i[data-p]", track).forEach((dot, p) => {
      const r = within.has(p) ? ratio(p, l) : null;
      dot.hidden = r === null;
      if (r === null) return;
      const out = !counted(p, l);
      dot.className = [out && "gone", old(p, l) && "old", pinned === p && "on"].filter(Boolean).join(" ");
      dot.style.left = `${place(r).toFixed(2)}%`;
      of++;
      if (r < 1 && !close(p, l)) wins++;
      if (out && gone(p, l)) notes.push(D.notes.gone[`${D.languages[l].id} ${D.programs[p].url.split("/").at(-2)}`]);
    });
    if (own !== null) track.querySelector(".mean").style.left = `${place(own).toFixed(2)}%`;
    track.setAttribute("aria-label", `${D.languages[l].name}, ${of} programs. Left and right step through them.`);
    say(row.querySelector("td.wins"), row.dataset.language === state.against || own === null ? "" : `${wins} of ${of}`);
  }
  rows.sort((a, b) => a.mean - b.mean);
  if (rows.some((row, i) => row !== row.parentNode.rows[i])) keep(() => rows[0].parentNode.append(...rows));

  notes.push(...Object.values(D.notes.old));
  $("notes").replaceChildren(...notes.map((text) => Object.assign(document.createElement("p"), { textContent: text })));

  // The kinds of work and the programs.
  for (const row of all("#kinds tr")) for (const cell of all("td", row)) {
    const r = mean(L[cell.dataset.l], row.dataset.kind);
    say(cell, figures(r));
    cell.className = cell.dataset.l === state.against ? "base" : r ? shade(r) : "none";
  }
  for (const cell of all("#work thead th")) {
    const sort = cell.firstElementChild.dataset.sort;
    if (sort === state.sort) cell.setAttribute("aria-sort", state.down ? "descending" : "ascending");
    else cell.removeAttribute("aria-sort");
    cell.classList.toggle("base", sort === state.against);
  }
  say($("about"), `${state.work === "all" ? "Every program." : `${work.name}: ${work.description}`} ${base}’s column is its own figure; the rest are multiples of it.`);
  const lines = all("#programs tr[data-p]");
  for (const row of lines) {
    const p = Number(row.dataset.p);
    row.hidden = !within.has(p);
    row.classList.toggle("on", pinned === p);
    const own = median(p, L[state.against]);
    say(row.querySelector(".abs"), own === null ? "" : `${base} ${written(own)}`);
    for (const cell of all("td", row)) {
      const l = L[cell.dataset.l], r = ratio(p, l);
      if (cell.dataset.l === state.against) {
        say(cell, own === null ? "–" : written(own));
        cell.className = "base";
      } else {
        const near = r !== null && close(p, l);
        say(cell, figures(r) + (r !== null && gone(p, l) ? "†" : ""));
        cell.className = r === null ? "none" : near ? "close" : shade(r);
        cell.classList.toggle("long", cell.textContent.length > 5);
      }
    }
  }
  const key = (row) => {
    const p = Number(row.dataset.p);
    if (state.sort === "name") return p;
    return (state.sort === state.against ? median(p, L[state.sort]) : ratio(p, L[state.sort])) ?? (state.down ? -Infinity : Infinity);
  };
  lines.sort((a, b) => (key(a) - key(b)) * (state.down ? -1 : 1) || a.dataset.p - b.dataset.p);
  if (lines.some((row, i) => row !== $("programs").rows[i + 1])) keep(() => $("programs").append(...lines));
}
// Moving a row drops the focus inside it, so put it back.
function keep(move) {
  const focused = document.activeElement;
  move();
  if (focused !== document.activeElement) focused.focus({ preventScroll: true });
}

// ---- the view, kept in the address so that it can be shared
// A language with no figures to show cannot be the one compared with.
const known = (view) => (D.figures.time.some((found) => found[L[view.against]]) ? view : { ...view, against: start.against });
function go(change) {
  hide();
  state = known({ ...state, ...change });
  const found = new URLSearchParams(Object.entries(state).filter(([key, value]) => value !== start[key]));
  history.replaceState(null, "", found.size ? `#${found}` : location.pathname + location.search);
  draw();
}
function read() {
  const found = { ...start, ...Object.fromEntries(new URLSearchParams(location.hash.slice(1))) };
  const real = D.measures.some((m) => m.id === found.measure) && found.against in L && D.kinds.some((k) => k.id === found.work) && (found.sort === "name" || found.sort in L);
  state = known(real ? found : { ...start });
  draw();
}
document.addEventListener("click", (event) => {
  const at = event.target.closest("button")?.dataset ?? {};
  if (at.measure) go({ measure: at.measure });
  else if (at.against) go({ against: at.against });
  else if (at.work) go({ work: at.work });
  else if (at.sort) go({ sort: at.sort, down: state.sort === at.sort && !state.down ? "1" : "" });
});
addEventListener("hashchange", read);

// ---- one figure in full, for a dot or a cell
const tip = $("tip");
function light(p) {
  for (const track of all(".track")) all("i[data-p]", track).forEach((dot, i) => dot.classList.toggle("on", i === p));
  for (const row of all("#programs tr[data-p]")) row.classList.toggle("on", Number(row.dataset.p) === p);
}
let anchor = null;
// Beside its mark, wherever the page is scrolled, while the mark is in view.
function settle() {
  const box = anchor.getBoundingClientRect(), room = document.documentElement.clientWidth;
  if (box.bottom < 0 || box.top > innerHeight) return hide();
  tip.style.left = `${Math.max(8, Math.min(room - tip.offsetWidth - 8, box.left + box.width / 2 - tip.offsetWidth / 2))}px`;
  const above = box.top - tip.offsetHeight - 8;
  tip.style.top = `${above > 8 ? above : box.bottom + 8}px`;
}
function show(p, l, mark, pin = false) {
  const program = D.programs[p], name = D.languages[l].name, base = D.languages[L[state.against]].name;
  const [middle, low, high] = spanned(p, l), r = ratio(p, l), own = median(p, L[state.against]);
  const line = (text, tag = "div") => Object.assign(document.createElement(tag), { textContent: text });
  const lines = [line(`${figures(r)}× ${base}`, "b"), line(`${name} on ${program.title}: ${written(middle)}${low < high ? `, from ${written(low)} to ${written(high)}` : ""}`)];
  if (l === L[state.against]) lines.shift();
  else {
    lines.push(line(`${base}: ${written(own)}`));
    if (close(p, l)) lines.push(line("Too close to call: the samples overlap."));
  }
  if (gone(p, l)) lines.push(line("† Left out of the means."));
  if (old(p, l)) lines.push(line("Measured before the source was last edited."));
  if (pin) lines.push(Object.assign(line("The program and its code", "a"), { href: program.url }));
  tip.replaceChildren(...lines);
  tip.classList.toggle("pinned", pin);
  tip.hidden = false;
  anchor = mark;
  settle();
  light(p);
}
function hide() {
  tip.hidden = true;
  pinned = null;
  light(null);
}
const dots = (track) => all("i[data-p]:not([hidden])", track).sort((a, b) => parseFloat(a.style.left) - parseFloat(b.style.left));
const showDot = (dot, pin) => show(Number(dot.dataset.p), L[dot.closest("tr").dataset.language], dot, pin);
function nearest(track, x) {
  const away = (dot) => { const box = dot.getBoundingClientRect(); return Math.abs(box.left + box.width / 2 - x); };
  const found = dots(track).reduce((best, dot) => (!best || away(dot) < away(best) ? dot : best), null);
  return found && away(found) < 24 ? found : null;
}
const cellOf = (target) => target.closest?.("#programs td:not(.none)");
const showCell = (cell, pin) => show(Number(cell.parentNode.dataset.p), L[cell.dataset.l], cell, pin);
document.addEventListener("pointermove", (event) => {
  if (event.pointerType !== "mouse" || pinned !== null) return;
  const track = event.target.closest?.(".track"), cell = cellOf(event.target), row = event.target.closest?.("#programs tr[data-p]");
  const dot = track && nearest(track, event.clientX);
  if (dot) showDot(dot);
  else if (cell) showCell(cell);
  else if (row) { tip.hidden = true; light(Number(row.dataset.p)); }
  else if (!tip.contains(event.target)) hide();
});
document.addEventListener("click", (event) => {
  if (event.target.closest("button, a, #tip")) return;
  const track = event.target.closest(".track"), cell = cellOf(event.target);
  const dot = track && nearest(track, event.clientX);
  hide();
  if (dot) { showDot(dot, true); pinned = Number(dot.dataset.p); }
  else if (cell) { showCell(cell, true); pinned = Number(cell.parentNode.dataset.p); }
});
addEventListener("scroll", () => { if (!tip.hidden) settle(); }, { passive: true });

// The keyboard: a strip, and the programs' table, are one stop each, and the
// arrows move within.
let current = null;
function focusCell(cell) {
  if (!cell) return;
  all('#programs td[tabindex="0"]').forEach((other) => (other.tabIndex = -1));
  cell.tabIndex = 0;
  cell.focus();
}
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape") return hide();
  const track = event.target.closest(".track"), cell = event.target.closest("#programs td"), across = { ArrowLeft: -1, ArrowRight: 1 }[event.key], down = { ArrowUp: -1, ArrowDown: 1 }[event.key];
  if (track && across) {
    const found = dots(track), at = found.findIndex((dot) => dot.classList.contains("on"));
    current = found[at < 0 ? (across > 0 ? 0 : found.length - 1) : Math.min(found.length - 1, Math.max(0, at + across))];
    showDot(current);
  } else if (cell && (across || down)) {
    if (across) focusCell(cell.parentNode.cells[cell.cellIndex + across]?.matches("td") ? cell.parentNode.cells[cell.cellIndex + across] : null);
    else {
      let row = cell.parentNode;
      do row = down > 0 ? row.nextElementSibling : row.previousElementSibling; while (row?.hidden);
      focusCell(row?.matches("[data-p]") ? row.cells[cell.cellIndex] : null);
    }
  } else if (event.key === "Enter" && (cell || (track && !tip.hidden))) {
    const p = cell ? cell.parentNode.dataset.p : current?.dataset.p;
    if (p !== undefined) location.href = D.programs[p].url;
    return;
  } else return;
  event.preventDefault();
});
document.addEventListener("focusin", (event) => {
  const cell = cellOf(event.target);
  if (cell && cell.matches(":focus-visible")) setTimeout(() => { if (document.activeElement === cell) showCell(cell); });
});
document.addEventListener("focusout", (event) => { if (event.target.closest?.(".track, #programs td") && pinned === null) hide(); });
let wide = innerWidth;
addEventListener("resize", () => { if (innerWidth !== wide) { wide = innerWidth; hide(); scale(); } });
read();
