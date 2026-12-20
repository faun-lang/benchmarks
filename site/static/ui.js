// What the pages do beyond showing: a definition or a dot's program on
// demand, the choice of measure kept in the address, and sorting a table by
// a column. Without it every page still
// shows its figures: titles give the definitions on hover, and each tab is a
// link to its view.

document.addEventListener("DOMContentLoaded", () => {
  // One box for every definition and dot. It opens on a tap, a click or a
  // key and stays until a second one, a tap outside or Escape; with a mouse
  // it also opens on hover, and closes when the pointer leaves.
  const pop = document.createElement("div");
  pop.className = "pop";
  pop.hidden = true;
  pop.setAttribute("role", "dialog");
  document.body.append(pop);
  let owner = null;
  let pinned = false;
  let timer = 0;

  function place(anchor) {
    const at = anchor.getBoundingClientRect();
    const width = pop.offsetWidth;
    const height = pop.offsetHeight;
    const room = document.documentElement.clientWidth;
    const left = Math.min(Math.max(8, at.left + at.width / 2 - width / 2), room - width - 8);
    let top = at.bottom + 8;
    if (top + height > window.innerHeight - 8 && at.top - height - 8 > 8) top = at.top - height - 8;
    pop.style.left = `${left}px`;
    pop.style.top = `${top}px`;
  }

  function show(anchor, fill, pin, focus = false) {
    clearTimeout(timer);
    if (owner && owner !== anchor) close();
    owner = anchor;
    pinned = pin;
    pop.replaceChildren();
    fill(pop);
    pop.hidden = false;
    place(anchor);
    anchor.classList.add("on");
    if (anchor.matches("button")) anchor.setAttribute("aria-expanded", "true");
    if (focus) pop.querySelector("button, a")?.focus();
  }

  function close() {
    clearTimeout(timer);
    pop.hidden = true;
    if (owner) {
      owner.classList.remove("on");
      if (owner.matches("button")) owner.setAttribute("aria-expanded", "false");
    }
    owner = null;
    pinned = false;
  }

  function later() {
    clearTimeout(timer);
    if (!pinned) timer = setTimeout(close, 200);
  }

  pop.addEventListener("pointerenter", () => clearTimeout(timer));
  pop.addEventListener("pointerleave", (event) => {
    if (event.pointerType === "mouse") later();
  });
  // What a tap outside just closed, so that the same tap does not open it
  // again.
  let dismissed = null;
  document.addEventListener("pointerdown", (event) => {
    dismissed = null;
    if (owner && !pop.contains(event.target) && !owner.contains(event.target)) {
      if (pinned) dismissed = owner;
      close();
    }
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && owner) {
      const back = owner;
      close();
      back.focus();
    }
  });
  window.addEventListener("resize", close);
  window.addEventListener("scroll", () => owner && place(owner), { passive: true });

  function text(into, words, tag = "p") {
    const element = document.createElement(tag);
    element.textContent = words;
    into.append(element);
    return element;
  }

  // Sorting: the rows of each group by a column, least first, then the
  // reverse. A group's heading row stays on top, and a row with no figure
  // stays last.
  function sort(head, ascending) {
    const table = head.closest("table");
    const index = head.cellIndex;
    for (const other of table.tHead.rows[0].cells) other.removeAttribute("aria-sort");
    head.setAttribute("aria-sort", ascending ? "ascending" : "descending");
    const key = (row) => {
      const cell = row.cells[index];
      if (index === 0) return cell.textContent.trim().toLowerCase();
      return cell.dataset.value === undefined ? null : Number(cell.dataset.value);
    };
    for (const body of table.tBodies) {
      const rows = [...body.rows].filter((row) => !row.classList.contains("group"));
      rows.sort((a, b) => {
        const x = key(a);
        const y = key(b);
        if (x === null || y === null) return (x === null) - (y === null);
        const order = x < y ? -1 : x > y ? 1 : 0;
        return ascending ? order : -order;
      });
      body.append(...rows);
    }
  }

  // A definition's button, or a table's heading, which also offers to sort.
  function fill(trigger) {
    return (into) => {
      const words = trigger.dataset.tip;
      if (words) text(into, words);
      if (!trigger.matches(".head")) return;
      const head = trigger.closest("th");
      const ascending = head.getAttribute("aria-sort") !== "ascending";
      const button = document.createElement("button");
      button.type = "button";
      button.className = "sort";
      button.textContent = head.cellIndex === 0
        ? ascending ? "Sort by name" : "Sort by name, reversed"
        : ascending ? "Sort, least first" : "Sort, most first";
      button.addEventListener("click", () => {
        sort(head, ascending);
        const back = owner;
        close();
        back?.focus();
      });
      into.append(button);
    };
  }

  for (const trigger of document.querySelectorAll(".tip, .head, td[data-tip]")) {
    trigger.removeAttribute("title");
    if (trigger.matches("button")) trigger.setAttribute("aria-expanded", "false");
    trigger.addEventListener("click", (event) => {
      if (owner === trigger && pinned) close();
      // A click from a key has no pointer, and moves into the box.
      else show(trigger, fill(trigger), true, event.detail === 0 && trigger.matches(".head"));
    });
    trigger.addEventListener("pointerenter", (event) => {
      if (event.pointerType !== "mouse" || (owner === trigger && pinned)) return;
      clearTimeout(timer);
      timer = setTimeout(() => show(trigger, fill(trigger), false), 150);
    });
    trigger.addEventListener("pointerleave", (event) => {
      if (event.pointerType === "mouse") later();
    });
  }

  // The strip: a dot's program on a tap, a click, a hover or the arrow keys,
  // the nearest dot to the pointer answering, so a dot need not be hit dead
  // on.
  for (const figure of document.querySelectorAll(".strip")) {
    const programs = JSON.parse(figure.querySelector("script").textContent);
    const base = figure.dataset.base.replace(/\/?$/, "/");
    for (const track of figure.querySelectorAll(".track")) {
      const dots = [...track.querySelectorAll(".dot")].sort(
        (a, b) => parseFloat(a.style.left) - parseFloat(b.style.left),
      );
      const language = track.closest("tr").querySelector("th").textContent.trim();
      let at = -1;
      const about = (dot) => (into) => {
        const [title, origin, page] = programs[Number(dot.dataset.i)];
        text(into, dot.dataset.v, "strong").className = "value";
        const link = document.createElement("a");
        link.href = `${base}${page}`;
        link.textContent = title;
        text(into, "", "p").append(link);
        text(into, `${origin} · ${language}`).className = "muted";
        if (dot.classList.contains("off")) {
          const low = parseFloat(dot.style.left) < 50;
          const edge = `${low ? "1/" : ""}${figure.dataset.span}×`;
          text(into, `Off the scale, drawn at ${edge}.`).className = "muted";
        }
      };
      const nearest = (event, reach) => {
        const box = track.getBoundingClientRect();
        let best = null;
        let distance = reach;
        for (const dot of dots) {
          const x = box.left + (parseFloat(dot.style.left) / 100) * box.width;
          if (Math.abs(x - event.clientX) <= distance) {
            distance = Math.abs(x - event.clientX);
            best = dot;
          }
        }
        return best;
      };
      track.addEventListener("pointermove", (event) => {
        if (event.pointerType !== "mouse" || pinned) return;
        const dot = nearest(event, 12);
        if (dot && dot !== owner) show(dot, about(dot), false);
        else if (!dot) later();
      });
      track.addEventListener("pointerleave", (event) => {
        if (event.pointerType === "mouse") later();
      });
      track.addEventListener("click", (event) => {
        const dot = nearest(event, 22);
        if (!dot || dot === dismissed || (dot === owner && pinned)) return close();
        at = dots.indexOf(dot);
        show(dot, about(dot), true);
      });
      track.addEventListener("keydown", (event) => {
        const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
        if (event.key === "Home") at = 0;
        else if (event.key === "End") at = dots.length - 1;
        else if (step) at = at < 0 ? 0 : Math.min(Math.max(at + step, 0), dots.length - 1);
        else return;
        event.preventDefault();
        show(dots[at], about(dots[at]), true);
      });
    }
  }

  // The choice of measure: the view is shown in place, and its fragment kept
  // in the address so that it can be linked.
  for (const switcher of document.querySelectorAll(".switcher")) {
    const views = [...switcher.querySelectorAll(".view")];
    const measures = [...switcher.querySelectorAll("[data-measure]")];
    switcher.classList.add("js");
    const select = (id) => {
      const view = views.find((view) => view.id === id) || switcher.querySelector(".view.default");
      const measure = view.id.slice(3);
      for (const other of views) other.classList.toggle("shown", other === view);
      for (const tab of measures) tab.toggleAttribute("aria-current", tab.dataset.measure === measure);
    };
    for (const tab of measures) {
      tab.addEventListener("click", (event) => {
        event.preventDefault();
        const id = tab.getAttribute("href").slice(1);
        select(id);
        history.replaceState(null, "", `#${id}`);
      });
    }
    select(location.hash.slice(1));
    window.addEventListener("hashchange", () => {
      if (views.some((view) => view.id === location.hash.slice(1))) select(location.hash.slice(1));
    });
  }

  // A program's code: two panes side by side, at first the languages listed
  // first and last in languages.toml, each with a tab for every language. Where there is room for one, the second
  // is not shown. Arrow keys move between a pane's tabs.
  const element = (tag, attributes = {}, ...children) => {
    const made = document.createElement(tag);
    for (const [name, value] of Object.entries(attributes)) made.setAttribute(name, value);
    made.append(...children);
    return made;
  };
  let panesMade = 0;
  for (const code of document.querySelectorAll(".code")) {
    const sources = [...code.querySelectorAll(".panes .source")].map((source) => ({
      language: source.dataset.language,
      name: source.dataset.name,
      lines: source.dataset.lines,
      url: source.dataset.url,
      html: source.querySelector("code").innerHTML,
      figures: source.querySelector(".stats"),
    }));
    if (!sources.length) continue;
    const named = (language) => sources.find((source) => source.language === language);
    const first = sources[0].language;
    const second = sources[sources.length - 1].language;
    const pane = (shown) => {
      const id = `code-${++panesMade}`;
      const tabs = sources.map((source) =>
        element(
          "button",
          { type: "button", role: "tab", "aria-controls": id, "data-language": source.language },
          source.name,
        ),
      );
      const lines = element("span", { class: "lines" });
      const link = element("a", {}, "On GitHub");
      const gutter = element("pre", { class: "gutter", "aria-hidden": "true" });
      const text = element("code");
      const body = element("pre", {}, text);
      const figures = element("dl", { class: "stats" });
      const show = (language) => {
        const source = named(language);
        for (const tab of tabs) {
          const on = tab.dataset.language === language;
          tab.setAttribute("aria-selected", on);
          tab.tabIndex = on ? 0 : -1;
        }
        text.innerHTML = source.html;
        body.setAttribute("aria-label", `${source.name} source`);
        lines.textContent = `${source.lines} lines`;
        link.href = source.url;
        const count = source.html.replace(/\n$/, "").split("\n").length;
        gutter.textContent = Array.from({ length: count }, (_, at) => at + 1).join("\n");
        figures.replaceChildren(...(source.figures ? source.figures.cloneNode(true).children : []));
        figures.hidden = !source.figures;
      };
      tabs.forEach((tab, at) => {
        tab.addEventListener("click", () => show(tab.dataset.language));
        tab.addEventListener("keydown", (event) => {
          const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
          if (!step) return;
          const next = tabs[(at + step + tabs.length) % tabs.length];
          next.focus();
          show(next.dataset.language);
        });
      });
      show(shown);
      return element(
        "section",
        { class: "viewer" },
        element(
          "div",
          { class: "head" },
          element("div", { role: "tablist", "aria-label": "Language" }, ...tabs),
          element("span", { class: "about" }, lines, link),
        ),
        figures,
        element("div", { class: "body", id, role: "tabpanel", tabindex: "0" }, gutter, body),
      );
    };
    code.querySelector(".panes").replaceWith(element("div", { class: "compare" }, pane(first), pane(second)));
  }
});
