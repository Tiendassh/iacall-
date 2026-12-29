(() => {
  const views = [...document.querySelectorAll(".view")];
  const navButtons = [...document.querySelectorAll("[data-view]")];
  const goButtons = [...document.querySelectorAll("[data-go]")];

  function showView(name) {
    const target = document.getElementById("view-" + name);
    if (!target) return;
    views.forEach(view => view.classList.toggle("active", view === target));
    navButtons.forEach(button => button.classList.toggle("active", button.dataset.view === name));
    window.scrollTo({ top: 0, behavior: "smooth" });
    history.replaceState(null, "", "#" + name);
  }

  navButtons.forEach(button => button.addEventListener("click", () => showView(button.dataset.view)));
  goButtons.forEach(button => button.addEventListener("click", () => showView(button.dataset.go)));

  const initial = location.hash.replace("#", "");
  if (initial) showView(initial);
})();