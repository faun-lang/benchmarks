// Sorting a table of figures by a column: a click on its heading sorts the
// rows of each group by it, least first, and a second click reverses that. A
// group's heading row stays on top, and a row with no figure stays last.

document.addEventListener("DOMContentLoaded", () => {
  for (const table of document.querySelectorAll("table.figures")) {
    const heads = [...table.tHead.rows[0].cells];
    heads.forEach((head, index) => {
      const button = head.querySelector("button");
      if (!button) return;
      button.addEventListener("click", () => {
        const ascending = head.getAttribute("aria-sort") !== "ascending";
        for (const other of heads) other.removeAttribute("aria-sort");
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
      });
    });
  }
});
