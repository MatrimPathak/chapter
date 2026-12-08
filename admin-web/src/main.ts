import "./styles.css";

import type { User } from "firebase/auth";

import { AdminApi } from "./api";
import { h, replace, toast } from "./dom";
import {
  callerFor,
  missingConfig,
  signIn,
  signOut,
  startFirebase,
  useEmulators,
  watchUser,
  type Firebase,
} from "./firebase";
import { accessFor } from "./gate";
import { hrefFor, navKey, parseRoute, type Route } from "./routes";
import { initTheme, themeToggle } from "./theme";
import { editView } from "./views/bookForm";
import { catalogueView } from "./views/catalogue";
import { chapterAddView, chapterBookView } from "./views/chapterBook";
import {
  authorView,
  authorsView,
  seriesListView,
  seriesView,
} from "./views/chapterPeople";
import type { ViewContext } from "./views/context";
import { findView } from "./views/find";
import { mergeView } from "./views/merge";
import { overviewView } from "./views/overview";
import { reportsView } from "./views/reports";

const root = document.getElementById("app")!;

const NAV: { key: string; label: string; route: Route }[] = [
  { key: "overview", label: "At a glance", route: { name: "overview" } },
  { key: "add", label: "Add a book", route: { name: "add" } },
  {
    key: "catalogue",
    label: "Your books",
    route: { name: "catalogue", query: "" },
  },
  {
    key: "authors",
    label: "Authors",
    route: { name: "authors", query: "" },
  },
  {
    key: "seriesList",
    label: "Series",
    route: { name: "seriesList", query: "" },
  },
  {
    key: "find",
    label: "Hardcover catalog",
    route: { name: "find", query: "" },
  },
  {
    key: "reports",
    label: "Reported issues",
    route: { name: "reports", status: "open" },
  },
  {
    key: "merge",
    label: "Merge duplicates",
    route: { name: "merge", keep: "", duplicate: "" },
  },
];

function brand(): HTMLElement {
  return h(
    "div",
    { class: "brand" },
    h("span", { class: "brand-mark", "aria-hidden": "true" }, "C"),
    h("span", {}, "Chapter ", h("em", {}, "Admin")),
  );
}

function emulatorBadge(): HTMLElement | false {
  return (
    useEmulators &&
    h(
      "span",
      { class: "badge", title: "Talking to the local Firebase emulators" },
      "Emulators",
    )
  );
}

/** Signed out, not an admin, or missing setup: one centred card. */
function card(...children: (Node | string | false | null)[]): HTMLElement {
  return h(
    "main",
    { class: "gate" },
    h("div", { class: "gate-card" }, brand(), emulatorBadge(), ...children),
  );
}

function signInCard(fb: Firebase): HTMLElement {
  const button = h(
    "button",
    { class: "btn btn-primary btn-wide", type: "button" },
    "Sign in with Google",
  );
  const err = h("p", { class: "form-error", role: "alert", hidden: true });
  button.addEventListener("click", async () => {
    button.disabled = true;
    err.hidden = true;
    try {
      await signIn(fb.auth);
    } catch (e) {
      const code = (e as { code?: string }).code ?? "";
      if (
        code !== "auth/popup-closed-by-user" &&
        code !== "auth/cancelled-popup-request"
      ) {
        err.textContent =
          code === "auth/popup-blocked"
            ? "Your browser blocked the sign-in window. Allow pop-ups for this site."
            : "Couldn't sign in. Try again.";
        err.hidden = false;
      }
      button.disabled = false;
    }
  });
  return card(
    h("h1", {}, "Catalog tools"),
    h(
      "p",
      { class: "muted" },
      "Add, correct and merge books in Chapter's catalog, and work through what readers report. For Chapter admins only.",
    ),
    button,
    err,
  );
}

function notAdminCard(fb: Firebase, user: User): HTMLElement {
  return card(
    h("h1", {}, "Admins only"),
    h(
      "p",
      { class: "muted" },
      `You're signed in as ${user.email ?? "this account"}, which isn't a Chapter admin.`,
    ),
    h(
      "p",
      { class: "small muted" },
      "If you were just made an admin, sign out and in again.",
    ),
    h(
      "button",
      {
        class: "btn btn-quiet btn-wide",
        type: "button",
        onclick: () => void signOut(fb.auth),
      },
      "Sign out",
    ),
  );
}

function setupCard(missing: string[]): HTMLElement {
  return card(
    h("h1", {}, "Setup needed"),
    h(
      "p",
      { class: "muted" },
      "This build has no Firebase settings. Add them to admin-web/.env.local (see .env.example) and build again:",
    ),
    h(
      "ul",
      { class: "small" },
      missing.map((m) => h("li", {}, h("code", {}, m))),
    ),
  );
}

function shell(
  fb: Firebase,
  user: User,
): { el: HTMLElement; content: HTMLElement; setActive(key: string): void } {
  const links = NAV.map((n) =>
    h("a", { href: hrefFor(n.route), "data-key": n.key }, n.label),
  );
  const content = h("main", {
    class: "content",
    id: "content",
    tabindex: "-1",
  });
  const el = h(
    "div",
    { class: "shell" },
    h(
      "a",
      {
        class: "skip",
        href: "#content",
        onclick: (e: Event) => {
          e.preventDefault();
          content.focus();
        },
      },
      "Skip to content",
    ),
    h(
      "aside",
      { class: "sidebar" },
      h(
        "a",
        { href: hrefFor({ name: "overview" }), class: "brand-link" },
        brand(),
      ),
      emulatorBadge(),
      h("nav", { class: "nav", "aria-label": "Admin" }, links),
      h(
        "div",
        { class: "account" },
        h(
          "span",
          { class: "small muted", title: user.email ?? "" },
          user.email ?? user.displayName ?? "Signed in",
        ),
        h(
          "button",
          {
            class: "btn btn-small btn-quiet",
            type: "button",
            onclick: () => void signOut(fb.auth),
          },
          "Sign out",
        ),
        themeToggle(),
      ),
    ),
    content,
  );
  return {
    el,
    content,
    setActive(key) {
      for (const a of links) {
        const on = a.dataset.key === key;
        a.classList.toggle("active", on);
        if (on) a.setAttribute("aria-current", "page");
        else a.removeAttribute("aria-current");
      }
    },
  };
}

function viewFor(ctx: ViewContext, route: Route): HTMLElement {
  switch (route.name) {
    case "overview":
      return overviewView(ctx);
    case "add":
      return chapterAddView(ctx, route.partOf);
    case "catalogue":
      return catalogueView(ctx, route.query);
    case "book":
      return chapterBookView(ctx, route.id);
    case "authors":
      return authorsView(ctx, route.query);
    case "author":
      return authorView(ctx, route.id);
    case "seriesList":
      return seriesListView(ctx, route.query);
    case "series":
      return seriesView(ctx, route.id);
    case "edit":
      return editView(ctx, route.id);
    case "find":
      return findView(ctx, route.query);
    case "merge":
      return mergeView(ctx, route.keep, route.duplicate);
    case "reports":
      return reportsView(ctx, route.status);
  }
}

function start(): void {
  const missing = missingConfig();
  if (missing.length > 0) {
    replace(root, setupCard(missing));
    return;
  }
  const fb = startFirebase();
  const api = new AdminApi(callerFor(fb.functions));
  let current: ReturnType<typeof shell> | null = null;
  let currentUid: string | null = null;

  const render = () => {
    if (!current) return;
    const route = parseRoute(location.hash);
    current.setActive(navKey(route));
    replace(current.content, viewFor(ctx, route));
    document.title = `${current.content.querySelector("h1")?.textContent ?? "Admin"} · Chapter Admin`;
    window.scrollTo(0, 0);
  };

  const ctx: ViewContext = {
    api,
    go(route) {
      const href = hrefFor(route);
      if (location.hash === href) render();
      else location.hash = href;
    },
  };

  window.addEventListener("hashchange", render);
  window.addEventListener("unhandledrejection", (e) => {
    console.error(e.reason);
    toast("Something went wrong. Try again.");
  });

  watchUser(fb.auth, (user, claims) => {
    const access = accessFor(claims);
    if (!user || access === "signedOut") {
      current = null;
      currentUid = null;
      document.title = "Chapter Admin";
      replace(root, signInCard(fb));
    } else if (access === "notAdmin") {
      current = null;
      currentUid = null;
      document.title = "Chapter Admin";
      replace(root, notAdminCard(fb, user));
    } else if (currentUid !== user.uid) {
      // Token refreshes for the same admin keep the screen as it is.
      currentUid = user.uid;
      current = shell(fb, user);
      replace(root, current.el);
      render();
    }
  });
}

initTheme();
start();
