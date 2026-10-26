---
name: marp-slides
description: Create polished Marp presentation decks with SVG charts, dashboard components, speaker notes, and a repeatable export workflow. Use when the user asks for a presentation, conference talk, keynote, status/report deck, or to convert an outline into a Marp Markdown deck.
license: MIT
compatibility: Requires Marp CLI (`marp`) or `npx @marp-team/marp-cli`, plus `--html` and `--allow-local-files` for rich local export workflows.
metadata:
  upstream: https://github.com/robonuggets/marp-slides
  upstream_commit: 7ef93e98bcc728d4c2f0a8ea83b0d1ed8982ceef
  adapted_for: pi
---

# MARP Slides for Pi

Adapted from [robonuggets/marp-slides](https://github.com/robonuggets/marp-slides) for Pi.

This skill turns outlines, notes, PRDs, reports, or existing slide drafts into polished [Marp](https://marp.app) decks that live in the repo as Markdown and export cleanly to HTML, PDF, PPTX, notes, and PNG page previews.

## Before generating any deck

1. **Write the deck into the current working directory or project**, not into the skill directory.
2. **Read 2-3 example decks** from `examples/` that match the requested style before generating.
3. **Prefer one idea per slide.** If a slide clips or feels dense, split it.
4. **Use presenter notes** via HTML comments that are **not** Marp directives.
5. **Use relative paths only** for local images and assets.
6. **After writing the deck, export and QA it** with Marp, including PNG slide renders to catch overflow.

## Pi-specific workflow

### 1) Pick the right examples first

Read matching examples from `examples/`:

| Category | Examples to read |
|---|---|
| Data / dashboard | `examples/marp_facebook-ads.md`, `examples/marp_fitness.md`, `examples/marp_comparison.md` |
| Lifestyle / editorial | `examples/marp_coffee.md`, `examples/marp_wine-tasting.md`, `examples/marp_cocktail.md` |
| Guide / how-to | `examples/marp_garden.md`, `examples/marp_houseplant.md`, `examples/marp_home-gym.md` |
| Fun / creative | `examples/marp_kids-party.md`, `examples/marp_board-game.md`, `examples/marp_film-director.md` |
| Travel / location | `examples/marp_travel.md`, `examples/marp_walking-tour.md`, `examples/marp_road-trip.md` |
| Showcase / hero | `examples/marp_hero.md`, `examples/marp_apartment.md`, `examples/marp_wardrobe.md` |
| Reference / sampler | `examples/marp_sample.md` |

Use the examples to match **composition, spacing, slide density, and tone**, not just syntax.

### 2) Create the deck file

Write a deck into the working directory, for example:

```bash
./my-talk - marp.md
```

Frontmatter usually starts like:

```yaml
---
marp: true
theme: default
size: 16:9
paginate: true
---
```

### 3) Add speaker notes correctly

Use HTML comments that are **not directives**:

```markdown
## Slide title

Visible slide text.

<!--
Talk track for presenter.
These become speaker notes.
-->
```

Directive comments look like this and should only be used for Marp settings:

```markdown
<!-- _class: lead -->
<!-- _paginate: false -->
```

### 4) Export after writing

Prefer the installed `marp` binary when available. Otherwise use `npx @marp-team/marp-cli`.

```bash
# HTML
marp --html --allow-local-files deck.md -o deck.html

# PDF
marp --pdf --html --allow-local-files --browser-timeout 120 deck.md -o deck.pdf

# PowerPoint
marp --pptx --html --allow-local-files --browser-timeout 120 deck.md -o deck.pptx

# Speaker notes export
marp --notes deck.md -o deck-notes.txt
```

### 5) QA for clipping / overflow

Generate slide PNGs and inspect them:

```bash
marp --images png --html --allow-local-files deck.md -o /tmp/deck-pages
```

Marp will generate files like `/tmp/deck-pages.001`, `/tmp/deck-pages.002`, etc.
Use Pi's `read` tool on the generated PNGs to visually inspect for:

- clipped titles
- cropped cards
- overflowing bullets
- bottom notes that run off slide
- diagrams that became too dense

### 6) If a slide does not fit, fix in this order

1. Shorten the **title**.
2. Shorten the **subtitle**.
3. Reduce **padding / gaps** inside cards.
4. Reduce **font size** slightly on the densest element.
5. Collapse 3-4 bullets into 2-3 stronger ones.
6. Move the bottom note into speaker notes.
7. Split the slide.

Prefer splitting over cramming.

## Prerequisites

- Marp CLI (`marp`) or `npx @marp-team/marp-cli`
- Optional: VS Code extension **Marp for VS Code**
- Useful VS Code settings:
  - `markdown.marp.enableHtml: true`
  - `markdown.marp.allowLocalFiles: true`

## Core rules

- Slides separated by `---`
- YAML frontmatter controls theme/pagination/styles
- `enableHtml` / `--html` unlocks SVG, cards, charts, animations, and interactive elements
- Default 16:9 (1280x720)
- Relative paths only for local assets

## Dark starter template

The dark template uses Outfit 800 for headings and Raleway 100-200 for body text. CSS variables:

```css
@import url('https://fonts.googleapis.com/css2?family=Outfit:wght@400;600;700;800&family=Raleway:wght@100;200;300&display=swap');

:root {
  --accent: #ff6b1a; --accent-hover: #ff8c4a;
  --dark: #000; --card: #080808; --border: #111;
  --body: #999; --label: #666; --muted: #555; --light: #fff;
  --green: #22c55e; --red: #ef4444; --yellow: #f5a623;
}
section { background: var(--dark); color: var(--light); font-family: 'Raleway', sans-serif; font-weight: 200; padding: 56px 72px; }
h1 { font-family: 'Outfit'; font-weight: 800; font-size: 3em; color: var(--light); }
h2 { font-family: 'Raleway'; font-weight: 100; font-size: 1.3em; color: #888; }
h3 { font-family: 'Outfit'; font-weight: 600; font-size: 0.6em; color: var(--muted); text-transform: uppercase; letter-spacing: 0.2em; }
strong { color: var(--accent); font-weight: 300; }
section.lead { display: flex; flex-direction: column; justify-content: center; align-items: center; text-align: center; }
header { text-align: right; } header img { margin: 0; }
.row:hover { background: #0c0c0c; } .row { transition: background 0.2s; border-radius: 6px; }
details { background: var(--card); border: 1px solid var(--border); border-radius: 10px; padding: 14px 18px; margin-top: 8px; }
details summary { color: var(--accent); font-family: 'Outfit'; font-weight: 600; font-size: 0.8em; cursor: pointer; }
details p { color: var(--body); font-size: 0.78em; margin-top: 8px; }
.tag { font-family: 'Outfit'; font-weight: 600; font-size: 0.55em; letter-spacing: 0.12em; text-transform: uppercase; padding: 3px 10px; border-radius: 4px; }
abbr { text-decoration: none; border-bottom: 1px dotted #333; cursor: help; }
```

## Light theme

Swap vars: `--accent: #2563eb; --dark: #fafafa; --card: #fff; --border: #eee; --body: #666; --label: #bbb; --light: #1a1a1a;`
Use Space Grotesk + IBM Plex Mono or Plus Jakarta Sans.

## Heading hierarchy

- h1 = title slides (white, extra large)
- h2 = subtitle (grey, thin)
- h3 = section label (muted, uppercase, small)

## Font pairings (tested)

| Heading | Body | Use |
|---|---|---|
| Outfit 800 | Raleway 100 | Dashboard, data (default) |
| DM Serif Display | DM Sans 300 | Recipes, editorial |
| Space Grotesk 700 | IBM Plex Mono 300 | Travel, light themes |
| Sora 700 | Sora 200 | Product comparisons |
| Urbanist 800 | Urbanist 100 | Music, Spotify-style |
| Plus Jakarta Sans 800 | Plus Jakarta Sans 200 | Retros, team decks |

## Images

**Relative paths only** for local files.

- Logo header: `header: '![w:100](./logo.png)'`
- Photo bg: `![bg brightness:0.15](https://unsplash.com/photo-ID?w=1400)`
- Split: `![bg right:35% brightness:0.2 blur:3px](url)` or `![bg left:30%](url)`
- Centered inline images: wrap with a flex container and set width / border radius explicitly

## Dashboard components

### Metric card (gradient top border)

Card with `position:relative; overflow:hidden;` and absolute div at top with `background:linear-gradient(90deg, var(--accent), transparent); height:2px;`.

### Status dots

Green `#22c55e` = active, yellow `#f5a623` = learning, red `#ef4444` = paused.

### Verdict tags

```html
<span class="tag" style="background:#22c55e12; color:var(--green); border:1px solid #22c55e22;">Scale</span>
```

### Hover rows

Wrap content in `<div class="row">` for hover highlight effect.

## SVG charts

### Line / area chart

Use SVG `polyline` + `polygon` with gradient fill under the line.

### Pie / donut chart

Each segment is a separate `circle` with `stroke-dasharray` / `stroke-dashoffset`.
For `r=110`, circumference is about `691`.
Always `transform="rotate(-90 cx cy)"`.

### Gauge / half-circle meter

Use an SVG path arc for background and value arc, with a needle line from center.

### Donut ring

For `r=74`, circumference is about `465`.
Offset = `circ - (circ * pct/100)`.

### Sparkline

```html
<svg width="50" height="16"><polyline points="0,14 8,12 16,10 24,8 50,2" fill="none" stroke="#22c55e" stroke-width="1.2"/></svg>
```

### Stacked bar

Use a flex container with colored percentage-width segments.

### Vertical bar chart

Flex container with `align-items:flex-end` and gradient bars.

### Radar / spider

SVG polygon for grid and filled polygon for data shape.

## Interactive elements

- Collapsible: `<details><summary>Title</summary><p>Content</p></details>`
- Tooltip: `<abbr title="Full text">TERM</abbr>`
- Slider: `<input type="range" style="accent-color:var(--accent);" />`
- Checkbox: `<input type="checkbox" checked style="accent-color:var(--accent);" />`
- Progress: `<progress value="76" max="100" style="accent-color:var(--accent);"></progress>`

## Layout components

- Before/After Split — two flex panels
- Terminal Mockup — traffic light dots + monospace body
- Browser Mockup — dots + URL bar
- Chat Bubbles — left/right conversation layout
- Flowchart — boxes + SVG arrow connectors
- Timeline — vertical border-left + dot circles
- Card Row — `display:flex; gap:14px;`

## SVG icons

Use inline SVG icons sized for cards / labels / inline use.
Common icons in the upstream examples include:

- dollar
- heartbeat
- check
- arrow up/down
- x circle
- clock
- eye
- lightning
- warning
- search
- bars
- users
- globe
- lock
- book

## Export commands

```bash
marp deck.md --pdf --allow-local-files
marp deck.md --pptx --allow-local-files
marp deck.md --html --allow-local-files
marp deck.md --notes
marp deck.md --images png --allow-local-files
```

## Design rules

1. One idea per slide.
2. Use accent color for highlights, not for everything.
3. Body text should stay muted enough to preserve hierarchy.
4. Max about 6 rows on dense list slides.
5. Prefer charts over raw number dumps.
6. Use relative paths only for local images.
7. Always preview or render and check for overflow.
8. Use per-slide overrides like `_backgroundColor`, `_header`, `_paginate`, `_footer` when needed.

## Suggested final deliverables

For polished deck work, aim to produce:

- `deck.md` — editable Marp source
- `deck.html` — browser presentation
- `deck.pdf` — review / printable export
- `deck.pptx` — presenter-friendly share format
- `deck-notes.txt` — extracted speaker notes

## Upstream material

- Upstream README copied to `README.upstream.md`
- Reference examples in `examples/`
