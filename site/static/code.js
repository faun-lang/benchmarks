// A program's code: two frames side by side, at first the languages listed
// first and last in languages.toml, each with a tab for every language. Where
// there is room for one, the second is not shown. Arrow keys move between a
// frame's tabs. Without this, each source is folded under its name.
for (const folded of document.querySelectorAll(".sources")) {
  const sources = [...folded.querySelectorAll("details")];
  let made = 0;
  const frame = (shown) => {
    const figure = shown.querySelector("figure").cloneNode(true);
    const code = figure.querySelector("pre");
    code.id = `code-${++made}`;
    code.setAttribute("role", "tabpanel");
    const tabs = sources.map((source) => {
      const tab = document.createElement("button");
      tab.type = "button";
      tab.role = "tab";
      tab.textContent = source.dataset.language;
      tab.setAttribute("aria-controls", code.id);
      return tab;
    });
    const show = (at) => {
      const source = sources[at].querySelector("figure");
      tabs.forEach((tab, other) => {
        tab.setAttribute("aria-selected", other === at);
        tab.tabIndex = other === at ? 0 : -1;
      });
      figure.querySelector(".about").replaceWith(source.querySelector(".about").cloneNode(true));
      code.innerHTML = source.querySelector("pre").innerHTML;
      code.ariaLabel = source.querySelector("pre").ariaLabel;
      code.scrollTo(0, 0);
    };
    tabs.forEach((tab, at) => {
      tab.addEventListener("click", () => show(at));
      tab.addEventListener("keydown", (event) => {
        const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
        if (!step) return;
        const next = (at + step + tabs.length) % tabs.length;
        tabs[next].focus();
        show(next);
      });
    });
    const list = document.createElement("div");
    list.role = "tablist";
    list.ariaLabel = "Language";
    list.append(...tabs);
    figure.querySelector("figcaption").prepend(list);
    show(sources.indexOf(shown));
    return figure;
  };
  folded.replaceChildren(frame(sources[0]), frame(sources[sources.length - 1]));
  folded.classList.add("compare");
}
