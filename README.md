# kriznaraj.github.io

Personal site — profile, engineering case studies and résumé.
Built with Jekyll, deployed by GitHub Pages.

Live at **https://kriznaraj.github.io**

## Pages

| URL | Source | Layout |
|---|---|---|
| `/` | `index.html` | `default` |
| `/engineering-portfolio/` | `engineering-portfolio/index.md` | `prose` |
| `/resume/` | `resume.md` | `resume` |

## Content lives in `_data`, not in markup

The pages are structure; the content is YAML. To update the site, edit a data
file — no HTML changes needed.

| File | Drives |
|---|---|
| `profile.yml` | Name, positioning, scope, hero stats, nav, contact |
| `now.yml` | "What I'm building now" cards |
| `work.yml` | Foundations cards and side projects |
| `experience.yml` | The role timeline |
| `stack.yml` | Tech groupings |
| `education.yml` | Education, recognition and service |
| `resume.yml` | Résumé-only copy (summary, stack line, projects) |
| `casestudies.yml` | Contents rail on the case-studies page |

`resume.yml` supplies only what the résumé needs beyond the shared data — the
rest is pulled from the same files as the website, so the two cannot drift.

## Diagrams

Case-study diagrams are ```` ```mermaid ```` fences rendered client-side. Colours
are read from the live CSS custom properties, so diagrams follow the theme and
re-render when it is toggled.

Two gotchas when editing them:

- **Avoid mermaid's `{{ }}` hexagon shape.** Liquid evaluates `{{ … }}` before
  mermaid sees it, and the node silently disappears. Use `{ }` instead.
- Diagram strokes use `--muted`, not `--border` — the latter is tuned for large
  surfaces and vanishes on 1px lines.

## Local preview

Requires Jekyll. On macOS's system Ruby (2.6) install the GitHub Pages-matching
version rather than Jekyll 4, which needs Ruby ≥ 2.7:

```sh
gem install jekyll -v 3.9.5 --user-install
export PATH="$HOME/.gem/ruby/2.6.0/bin:$PATH"
```

Then either:

```sh
./preview.sh      # one-shot build, serves / and /engineering-portfolio/
jekyll serve      # rebuilds on save, better while editing
```

## Social card

`assets/og-cover.png` is generated from `assets/og-cover.src.html`. After editing
the source, regenerate it:

```sh
python3 -m http.server 8895 &
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  --headless=new --disable-gpu --hide-scrollbars --virtual-time-budget=9000 \
  --window-size=1200,630 --screenshot=assets/og-cover.png \
  "http://localhost:8895/assets/og-cover.src.html"
```

## Résumé PDF

Open `/resume/` and print to PDF. **Uncheck "Headers and footers"** in the print
dialog, or the page URL and a timestamp are printed on every page. Print styles
force a light palette and keep it to two A4 pages.
