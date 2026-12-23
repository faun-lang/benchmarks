// The theme: the system's, light or dark. base.css reads a choice from
// data-theme on the root. This runs before the page is drawn, so that a choice
// made earlier does not flash the other theme first. The script's own data-key
// is what the choice is stored under.

(() => {
  // Each with its icon.
  const THEMES = {
    system: '<circle cx="12" cy="12" r="8"/><path d="M12 4a8 8 0 0 1 0 16z" fill="currentColor"/>',
    light:
      '<circle cx="12" cy="12" r="4"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1 7 17M17 7l2.1-2.1"/>',
    dark: '<path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z"/>',
  };
  const { key } = document.currentScript.dataset;
  const root = document.documentElement;
  // What works only with scripts is styled by this.
  root.classList.add("js");

  // What was chosen before, or the system's where storage can't be read.
  function stored() {
    try {
      const theme = localStorage.getItem(key);
      if (Object.hasOwn(THEMES, theme)) return theme;
    } catch {}
    return "system";
  }

  function apply(theme) {
    if (theme === "system") delete root.dataset.theme;
    else root.dataset.theme = theme;
  }

  let theme = stored();
  apply(theme);

  document.addEventListener("DOMContentLoaded", () => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "theme";
    // The button shows the theme in force by its icon, and names it.
    const show = () => {
      button.innerHTML = `<svg viewBox="0 0 24 24" aria-hidden="true">${THEMES[theme]}</svg>`;
      button.title = `Theme: ${theme}`;
      button.setAttribute("aria-label", `Theme: ${theme}`);
    };
    show();
    button.addEventListener("click", () => {
      const names = Object.keys(THEMES);
      theme = names[(names.indexOf(theme) + 1) % names.length];
      apply(theme);
      show();
      try {
        localStorage.setItem(key, theme);
      } catch {}
    });
    document.querySelector(".masthead nav").append(button);
  });
})();
