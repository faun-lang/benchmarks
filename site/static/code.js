// A program's code: two panes side by side, at first the languages listed
// first and last in languages.toml, each with a tab for every language. Where
// there is room for one, the second is not shown. Arrow keys move between a
// pane's tabs. Without this, each source is folded under its name.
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
      element("div", { class: "body", id, role: "tabpanel", tabindex: "0" }, gutter, body),
    );
  };
  code.querySelector(".panes").replaceWith(element("div", { class: "compare" }, pane(first), pane(second)));
}
