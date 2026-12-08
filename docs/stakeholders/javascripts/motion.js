/* Motion + expand-card behaviour for Material instant navigation. */
(function () {
  const REVEAL_SELECTOR = [
    ".md-typeset .ctrim-card-grid > .ctrim-expand-card",
    ".md-typeset .ctrim-expand-card",
    ".md-typeset .ctrim-steps > li",
    ".md-typeset .ctrim-ui-preview",
    ".md-typeset .ctrim-audience__panel",
    ".md-typeset .ctrim-directory li",
    ".md-typeset .grid.cards > ul > li",
    ".md-typeset .admonition",
    ".md-typeset figure",
    ".md-typeset h2",
  ].join(", ");

  const HOVER_OPEN_DELAY_MS = 120;
  const HOVER_CLOSE_DELAY_MS = 100;
  const CLOSE_MS = 340;

  let observer = null;
  const cardCleanups = [];

  function prefersReducedMotion() {
    return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  }

  function canHover() {
    return window.matchMedia("(hover: hover) and (pointer: fine)").matches;
  }

  function disconnectObserver() {
    if (observer) {
      observer.disconnect();
      observer = null;
    }
  }

  function clearCardBindings() {
    while (cardCleanups.length) {
      const cleanup = cardCleanups.pop();
      cleanup();
    }
  }

  function prepareReveals(root) {
    const nodes = Array.from(root.querySelectorAll(REVEAL_SELECTOR));
    const seen = new Set();
    const unique = [];
    nodes.forEach((node) => {
      if (seen.has(node)) return;
      seen.add(node);
      unique.push(node);
    });

    unique.forEach((node, index) => {
      node.classList.add("reveal-on-scroll");
      node.dataset.revealDelay = String(Math.min(index % 6, 5));
      node.classList.remove("is-visible");
    });
    return unique;
  }

  function observeReveals(nodes) {
    disconnectObserver();
    if (!nodes.length || prefersReducedMotion()) {
      nodes.forEach((node) => node.classList.add("is-visible"));
      return;
    }

    observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          entry.target.classList.add("is-visible");
          observer.unobserve(entry.target);
        });
      },
      {
        root: null,
        rootMargin: "0px 0px -6% 0px",
        threshold: 0.08,
      }
    );

    nodes.forEach((node) => observer.observe(node));
  }

  function openCard(card, { pinned = false } = {}) {
    if (card._closeTimer) {
      window.clearTimeout(card._closeTimer);
      card._closeTimer = null;
    }
    card.open = true;
    card.classList.add("is-expanded");
    card.classList.toggle("is-pinned", pinned);
    card.classList.toggle("is-hover-open", !pinned);
  }

  function closeCard(card) {
    card.classList.remove("is-expanded", "is-hover-open", "is-pinned");
    if (prefersReducedMotion()) {
      card.open = false;
      return;
    }
    // Keep native `open` until the grid collapse finishes so the close animates.
    if (card._closeTimer) window.clearTimeout(card._closeTimer);
    card._closeTimer = window.setTimeout(() => {
      if (!card.classList.contains("is-expanded")) {
        card.open = false;
      }
      card._closeTimer = null;
    }, CLOSE_MS);
  }

  function bindExpandCard(card) {
    const summary = card.querySelector("summary");
    if (!summary) return;

    let openTimer = null;
    let leaveTimer = null;

    const clearIntentTimers = () => {
      if (openTimer) {
        window.clearTimeout(openTimer);
        openTimer = null;
      }
      if (leaveTimer) {
        window.clearTimeout(leaveTimer);
        leaveTimer = null;
      }
    };

    const onEnter = () => {
      if (!canHover() || prefersReducedMotion()) return;
      clearIntentTimers();
      openTimer = window.setTimeout(() => {
        if (card.classList.contains("is-pinned")) return;
        openCard(card, { pinned: false });
      }, HOVER_OPEN_DELAY_MS);
    };

    const onLeave = () => {
      if (!canHover()) return;
      clearIntentTimers();
      leaveTimer = window.setTimeout(() => {
        if (card.classList.contains("is-pinned")) return;
        closeCard(card);
      }, HOVER_CLOSE_DELAY_MS);
    };

    const onSummaryClick = (event) => {
      if (!canHover()) {
        // Touch / coarse pointer: let native details toggle, then sync classes.
        window.setTimeout(() => {
          if (card.open) {
            card.classList.add("is-expanded", "is-pinned");
            card.classList.remove("is-hover-open");
          } else {
            card.classList.remove("is-expanded", "is-hover-open", "is-pinned");
          }
        }, 0);
        return;
      }

      event.preventDefault();
      clearIntentTimers();
      if (card.classList.contains("is-pinned")) {
        closeCard(card);
      } else {
        openCard(card, { pinned: true });
      }
    };

    card.addEventListener("mouseenter", onEnter);
    card.addEventListener("mouseleave", onLeave);
    summary.addEventListener("click", onSummaryClick);

    cardCleanups.push(() => {
      clearIntentTimers();
      if (card._closeTimer) {
        window.clearTimeout(card._closeTimer);
        card._closeTimer = null;
      }
      card.removeEventListener("mouseenter", onEnter);
      card.removeEventListener("mouseleave", onLeave);
      summary.removeEventListener("click", onSummaryClick);
      card.classList.remove("is-expanded", "is-hover-open", "is-pinned");
    });
  }

  function bindExpandCards(root) {
    clearCardBindings();
    root.querySelectorAll("details.ctrim-expand-card").forEach(bindExpandCard);
  }

  function bindSearchTrigger(root) {
    const triggers = root.querySelectorAll("[data-md-toggle-search], .mdx-search-trigger");
    triggers.forEach((trigger) => {
      if (trigger.dataset.ctrimSearchBound === "1") return;
      trigger.dataset.ctrimSearchBound = "1";
      trigger.addEventListener("click", (event) => {
        event.preventDefault();
        const toggle = document.querySelector('[data-md-toggle="search"]');
        if (toggle instanceof HTMLInputElement) {
          toggle.checked = true;
          toggle.dispatchEvent(new Event("change"));
          const input = document.querySelector(".md-search__input");
          if (input instanceof HTMLInputElement) {
            window.setTimeout(() => input.focus(), 10);
          }
        }
      });
    });
  }

  function animateHomeHero() {
    const hero = document.querySelector(".mdx-hero");
    if (!hero) return;
    hero.classList.remove("is-ready");
    void hero.offsetWidth;
    hero.classList.add("is-ready");
  }

  function enhancePage() {
    const content =
      document.querySelector(".md-content") ||
      document.querySelector("article") ||
      document.body;
    const nodes = prepareReveals(content);
    observeReveals(nodes);
    bindExpandCards(content);
    bindSearchTrigger(document);
    animateHomeHero();
  }

  if (typeof document$ !== "undefined" && document$.subscribe) {
    document$.subscribe(enhancePage);
  } else if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", enhancePage);
  } else {
    enhancePage();
  }
})();
