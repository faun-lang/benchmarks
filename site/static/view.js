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
// Whether one language's samples and the baseline's are too close to call, as
// `close` in site_data.py works it out.
const close = (p, l) => {
  const [, low, high] = spanned(p, l), [, from, to] = spanned(p, L[state.against]);
  if (low <= to && from <= high) return true;
  const r = ratio(p, l);
  return kind().drifts && Math.max(r, 1 / r) < 1 + D.drift;
};
// A mean leaves out what bench.py leaves out, for the language or for the one
// it is compared with, and one of memory the programs that hold too little.
const small = (p, m = state.measure) => m === "memory" && D.programs[p].small;
const counted = (p, l, m) => !gone(p, l) && !gone(p, L[state.against]) && !small(p, m);
// Whether a figure of a program rests on a source edited since.
const stale = (p, l) => old(p, l) || old(p, L[state.against]);
const programs = (work = state.work) => D.programs.map((_, p) => p).filter((p) => work === "all" || D.programs[p].kinds.includes(work));
const within = (l, work, m) => programs(work).filter((p) => counted(p, l, m) && ratio(p, l, m) !== null);
const logs = (l, work, m) => within(l, work, m).map((p) => Math.log(ratio(p, l, m)));
const staleMean = (l, work, m) => within(l, work, m).some((p) => stale(p, l));
const average = (found) => found.reduce((sum, x) => sum + x, 0) / found.length;
const mean = (l, work, m) => {
  const found = logs(l, work, m);
  return found.length ? Math.exp(average(found)) : null;
};
// Its range, as `mean_range` in bench.py works it out.
const range = (l) => {
  const found = logs(l), middle = average(found);
  if (found.length < 2) return null;
  const error = Math.sqrt(found.reduce((sum, x) => sum + (x - middle) ** 2, 0) / (found.length - 1) / found.length);
  return [Math.exp(middle - 2 * error), Math.exp(middle + 2 * error)];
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

// ---- the scale of the strips, as `Scale` in site_data.py works it out: a log
// scale of nearly every figure, with the few beyond squeezed into its ends. It
// is one for every kind of work, so that picking one moves no dot.
const STEPS = Array.from({ length: 10 }, (_, i) => [1, 2, 3, 5].map((step) => Number(`${step}e${i - 5}`))).flat();
let place;
function scale() {
  const found = programs("all").flatMap((p) => D.languages.map((_, l) => ({ r: ratio(p, l), counts: counted(p, l) }))).filter(({ r }) => r !== null);
  const every = found.map(({ r }) => r), within = found.filter(({ counts }) => counts).map(({ r }) => r), few = D.outliers * every.length;
  const low = STEPS.findLast((step) => step < 1 && every.filter((r) => r < step).length <= few);
  const high = STEPS.find((step) => step > 1 && every.filter((r) => r > step).length <= few);
  const least = Math.min(...within, low), most = Math.max(...within, high);
  const left = every.some((r) => r < low) ? D.end : 0, right = every.some((r) => r > high) ? D.end : 0;
  const along = (r, start, end) => (start === end ? 0 : Math.min(1, Math.max(0, Math.log(r / start) / Math.log(end / start))));
  place = (r) => (r < low ? left * along(r, least, low) : r > high ? 100 - right * along(r, most, high) : left + (100 - left - right) * along(r, low, high));
  const ticks = STEPS.filter((step) => step >= low && step <= high);
  const end = (side, width) => `linear-gradient(var(--end), var(--end)) ${side} 0 / ${width}% 100% no-repeat`;
  $("languages").style.setProperty("--grid", [...ticks.map((at) => `linear-gradient(${at === 1 ? "var(--muted), var(--muted)" : "var(--rule), var(--rule)"}) ${place(at).toFixed(2)}% 0 / 1px 100% no-repeat`), end("0", left), end("100%", right)].join(", "));
  // The ends are labelled first and then 1, then whatever stands clear of the
  // labels there are, the powers of ten before the rest.
  const labels = [left && { at: left / 2, text: `<${low}` }, right && { at: 100 - right / 2, text: `>${high}` }].filter(Boolean);
  const powers = (at) => (at === 1 ? 0 : Number.isInteger(Math.log10(at)) ? 1 : 2), width = $("axis").clientWidth;
  for (const tick of ticks.filter((at) => !(left && at === low) && !(right && at === high)).sort((a, b) => powers(a) - powers(b)))
    if (labels.every(({ at }) => Math.abs(place(tick) - at) * width / 100 > 24)) labels.push({ at: place(tick), text: tick });
  $("axis").replaceChildren(...labels.sort((a, b) => a.at - b.at).map(({ at, text }) => {
    const label = document.createElement("span");
    label.style.left = `${at}%`;
    label.textContent = text;
    return label;
  }));
}

// ---- drawing
function draw() {
  scale();
  const base = D.languages[L[state.against]].name, work = D.kinds.find((k) => k.id === state.work), shown = new Set(programs());
  for (const element of all("[data-base]")) say(element, base);
  say($("scope").firstElementChild, state.work === "all" ? kind().name : `${kind().name}, ${work.name.toLowerCase()}`);
  for (const button of all("[data-measure]")) button.setAttribute("aria-pressed", button.dataset.measure === state.measure);
  for (const button of all("[data-against]")) button.setAttribute("aria-pressed", button.dataset.against === state.against);
  for (const button of all("[data-work]")) {
    button.setAttribute("aria-pressed", button.dataset.work === state.work);
    button.closest("tr").classList.toggle("is-picked", button.dataset.work === state.work);
  }

  const rows = all("#languages tbody tr");
  for (const row of rows) {
    const l = L[row.dataset.language], own = mean(l);
    row.mean = own ?? Infinity;
    row.classList.toggle("baseline", row.dataset.language === state.against);
    for (const cell of all(".measure", row)) {
      const r = mean(l, state.work, cell.dataset.of);
      say(cell, figures(r));
      cell.className = ["measure", cell.dataset.of === state.measure && "is-picked", r && shade(r), r && row.dataset.language !== state.against && staleMean(l, state.work, cell.dataset.of) && "old"].filter(Boolean).join(" ");
    }
    const track = row.querySelector(".track");
    track.classList.toggle("empty", own === null);
    let of = 0;
    all("i[data-p]", track).forEach((dot, p) => {
      const r = shown.has(p) ? ratio(p, l) : null;
      dot.hidden = r === null;
      if (r === null) return;
      const out = gone(p, l) || gone(p, L[state.against]);
      dot.className = [out && "gone", small(p) && "small", old(p, l) && "old", pinned === p && "on"].filter(Boolean).join(" ");
      dot.style.left = `${place(r).toFixed(2)}%`;
      of++;
    });
    if (own !== null) track.querySelector(".mean").style.left = `${place(own).toFixed(2)}%`;
    const [low, high] = (range(l) ?? [1, 1]).map(place), band = track.querySelector(".range").style;
    [band.left, band.width] = [`${low.toFixed(2)}%`, `${(high - low).toFixed(2)}%`];
    track.setAttribute("aria-label", `${D.languages[l].name}, ${of} programs. Left and right step through them.`);
  }
  rows.sort((a, b) => a.mean - b.mean);
  if (rows.some((row, i) => row !== row.parentNode.rows[i])) keep(() => rows[0].parentNode.append(...rows));

  // The kinds of work and the programs.
  for (const row of all("#kinds tr")) for (const cell of all("td", row)) {
    const r = mean(L[cell.dataset.l], row.dataset.kind);
    say(cell, figures(r));
    cell.className = cell.dataset.l === state.against ? "base" : r ? shade(r) : "none";
    cell.classList.toggle("old", cell.dataset.l !== state.against && r !== null && staleMean(L[cell.dataset.l], row.dataset.kind));
  }
  for (const cell of all("#work thead th")) {
    const sort = cell.firstElementChild.dataset.sort;
    if (sort === state.sort) cell.setAttribute("aria-sort", state.down ? "descending" : "ascending");
    else cell.removeAttribute("aria-sort");
    cell.classList.toggle("base", sort === state.against);
  }
  const lines = all("#programs tr[data-p]");
  for (const row of lines) {
    const p = Number(row.dataset.p);
    row.hidden = !shown.has(p);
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
        cell.classList.toggle("old", r !== null && stale(p, l));
      }
    }
  }
  const key = (row) => {
    const p = Number(row.dataset.p);
    if (state.sort === "name") return p;
    return (state.sort === state.against ? median(p, L[state.sort]) : ratio(p, L[state.sort])) ?? (state.down ? -Infinity : Infinity);
  };
  lines.sort((a, b) => (key(a) - key(b)) * (state.down ? -1 : 1) || a.dataset.p - b.dataset.p);
  if (lines.some((row, i) => row !== $("programs").rows[i])) keep(() => $("programs").append(...lines));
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
  const about = aboutOf(event.target);
  if (at.measure) go({ measure: at.measure });
  else if (at.against) go({ against: at.against });
  else if (at.work) go({ work: at.work });
  else if (at.sort) go({ sort: at.sort, down: state.sort === at.sort && !state.down ? "1" : "" });
  if (about) describe(about);
});
addEventListener("hashchange", read);

// ---- the popup: one program's figures, for a dot or a cell, or what a measure or
// a kind of work is
const tip = $("tip");
function light(p) {
  for (const track of all(".track")) all("i[data-p]", track).forEach((dot, i) => dot.classList.toggle("on", i === p));
  for (const row of all("#programs tr[data-p]")) row.classList.toggle("on", Number(row.dataset.p) === p);
}
let anchor = null;
// Clear of the dots, so that the other languages' can be seen: beside the page
// where there is room, else beside the strips, or under them on a phone. A
// cell's is by the cell, and a kind of work's clear of the other kinds.
function settle() {
  const box = anchor.getBoundingClientRect(), room = document.documentElement.clientWidth, wide = tip.offsetWidth, tall = tip.offsetHeight;
  if (box.bottom < 0 || box.top > innerHeight) return hide();
  const main = document.querySelector("main").getBoundingClientRect(), track = anchor.closest(".track"), about = aboutOf(anchor);
  const rows = $("languages").tBodies[0].getBoundingClientRect(), strip = track?.getBoundingClientRect();
  let left = box.left + box.width / 2 - wide / 2, top = box.top - tall - 8;
  if (top < 8) top = box.bottom + 8;
  if (about?.dataset.work && main.left - wide >= 32) [left, top] = [main.left - wide - 24, box.top - 8];
  if (!about && main.right + 16 + wide <= room) [left, top] = [main.right + 16, track ? rows.top : box.top];
  else if (track) [left, top] = strip.left - 16 > wide ? [strip.left - wide - 16, rows.top] : [left, rows.bottom + 8];
  tip.style.left = `${Math.max(8, Math.min(room - wide - 8, left))}px`;
  tip.style.top = `${Math.max(8, Math.min(innerHeight - tall - 8, top))}px`;
}
const line = (text, name = "", tag = "span") => Object.assign(document.createElement(tag), { textContent: text, className: name });
function open(mark, pin, ...lines) {
  tip.replaceChildren(...lines);
  tip.classList.toggle("pinned", pin);
  tip.hidden = false;
  anchor = mark;
  settle();
}
// A program's figure in every language, in the order of the rows above.
function show(p, l, mark, pin = false) {
  const program = D.programs[p];
  const title = pin ? Object.assign(line(program.title, "title", "a"), { href: program.url }) : line(program.title, "title");
  const lines = all("#languages tbody tr").map((row) => L[row.dataset.language]).filter((other) => spanned(p, other)).map((other) => {
    const found = line("", other === l ? "on" : "", "div"), name = line(D.languages[other].name), own = other === L[state.against];
    if (old(p, other)) name.append(" ", line("", "dot old", "i"));
    const near = !own && ratio(p, other) !== null && close(p, other);
    found.append(name, line(written(median(p, other))), line(figures(ratio(p, other)) + (gone(p, other) ? "†" : ""), near ? "close" : ""));
    return found;
  });
  open(mark, pin, title, ...lines);
  light(p);
}
// The browser's own popup for a title is slow, and never comes on a phone.
for (const button of all(":is([data-measure], [data-work])[title]")) {
  if (button.title) button.setAttribute("aria-description", button.title);
  button.removeAttribute("title");
}
const aboutOf = (target) => target.closest?.("button[aria-description]");
function describe(button) {
  if (anchor === button && !tip.hidden) return;
  const { measure, work } = button.dataset;
  const { name } = measure ? D.measures.find((m) => m.id === measure) : D.kinds.find((k) => k.id === work);
  light(null);
  open(button, false, line(name, "title"), line(button.getAttribute("aria-description"), "about"));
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
  const dot = track && nearest(track, event.clientX), about = aboutOf(event.target);
  if (dot) showDot(dot);
  else if (about) describe(about);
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
  const cell = cellOf(event.target), about = aboutOf(event.target);
  if (about?.matches(":focus-visible")) describe(about);
  if (cell && cell.matches(":focus-visible")) setTimeout(() => { if (document.activeElement === cell) showCell(cell); });
});
document.addEventListener("focusout", (event) => { if (event.target.closest?.(".track, #programs td, button[aria-description]") && pinned === null) hide(); });
let wide = innerWidth;
addEventListener("resize", () => { if (innerWidth !== wide) { wide = innerWidth; hide(); scale(); } });
read();
