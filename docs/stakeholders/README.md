# Stakeholder documentation

Audience-facing docs for CTRIM Community (`ctrim_app`): what the product is, who it serves, and what it does — not implementation notes.

## Published site

These files are built with **MkDocs Material** and deployed to **GitHub Pages** on push to `main` or a `*_development*` branch (when this folder or `mkdocs.yml` changes). The last push wins, whichever branch it came from.

| | |
|--|--|
| **Live site** | [https://deigoc.github.io/ctrim_app/](https://deigoc.github.io/ctrim_app/) |
| **Config** | `mkdocs.yml` (repo root) · `requirements-docs.txt` |
| **Workflow** | `.github/workflows/docs-pages.yml` |

**Screenshots to take:** one list in [how-to/screenshot-checklist.md](how-to/screenshot-checklist.md) (not in the public nav). Do not hunt per-page checklists.

Preview locally:

```bash
python3 -m venv .venv-docs && source .venv-docs/bin/activate
pip install -r requirements-docs.txt
mkdocs serve
```

Open http://127.0.0.1:8000 — only files under this folder are published (`docs_dir`). Theme extras live in `docs/stakeholders-theme/`; warm-editorial CSS/JS in `stylesheets/extra.css` and `javascripts/motion.js`. Agent handoffs under `docs/` stay private to the repo.

## Documents

| Doc | Status | Purpose |
|-----|--------|---------|
| [index.md](index.md) | Current | Site home |
| [servers-and-leaders.md](servers-and-leaders.md) | Current | Short start for people who serve or lead a ministry |
| [overview.md](overview.md) | Current | Product overview |
| [key-concepts.md](key-concepts.md) | Current | Glossary (post, serving, interest, …) |
| [events-and-bulletin.md](events-and-bulletin.md) | Current | Events & bulletin (filters, bookmarks, related) |
| [personal.md](personal.md) | Current | Profile, schedule, prefs, share / slide decks |
| [devotionals.md](devotionals.md) | Current | Daily chapter, journal, reminder, and who has submitted |
| [information.md](information.md) | Current | Churches, testimonials, CTRIM info |
| [cell-groups.md](cell-groups.md) | Current | Cell Groups (in development) |
| [people-and-roles.md](people-and-roles.md) | Current | Guest → community profile / serving → Leader / Area admin (+ capability grid) |
| [notifications.md](notifications.md) | Current | Location-based push alerts & broadcasts |
| [platforms.md](platforms.md) | Current | iOS / Android / web |
| [roadmap.md](roadmap.md) | Current | Priorities (update as they change) |
| [how-to/index.md](how-to/index.md) | Current | How-to guides hub |
| [how-to/posts/create-a-post.md](how-to/posts/create-a-post.md) | In progress | Create a post |
| [how-to/posts/edit-a-post.md](how-to/posts/edit-a-post.md) | In progress | Edit a post (by section) |
| [how-to/information/add-or-edit-information.md](how-to/information/add-or-edit-information.md) | In progress | Information records |
| [how-to/people/register-or-edit-users.md](how-to/people/register-or-edit-users.md) | In progress | Register / edit people |
| [how-to/media.md](how-to/media.md) | Reference | How to embed images, GIFs, video |
| [how-to/screenshot-checklist.md](how-to/screenshot-checklist.md) | Authoring | One capture list (not in public nav) |

Media files go in `assets/images/`, `assets/gifs/`, `assets/video/` using names from the [screenshot checklist](how-to/screenshot-checklist.md). Embed syntax: [how-to/media.md](how-to/media.md).

Add new pages here, then list them under `nav:` in `mkdocs.yml`. Status: **Current** = published baseline you edit as you go; **In progress** = how-tos still needing steps/screenshots.

## Continue on Cursor / cloud

In a new agent chat against **ctrim_app**, say:

> Continue stakeholder documentation from `docs/stakeholders/README.md` — edit living pages in plain language; finish how-to guides with steps and screenshots from `how-to/screenshot-checklist.md`. Do not add agent/dev handoff jargon; keep the Documents table status accurate (Current vs In progress).

Keep stakeholder copy non-technical. Put agent/dev handoffs in `docs/` (parent of this folder), not here.

### Keep in sync with the app

Major **user-facing** product changes should update the matching page here in the **implementation** chat that ships them (steering: always-on `maintain-agent-docs` rule + skill). Research leaves these pages on the live app; review reports stale copy. Skip for internal-only refactors. Map of areas → files is in `.cursor/skills/maintain-agent-docs/SKILL.md`.

### First-time GitHub Pages setup

After the workflow has run once on `main`:

1. Repo **Settings → Pages**
2. **Source:** GitHub Actions
3. Confirm the deploy succeeded under **Actions**
4. **Settings → Environments → github-pages → Deployment branches:** add `*_development*` next to `main`, or development pushes fail with "not allowed to deploy to github-pages"

Private repos need a plan that includes GitHub Pages.
