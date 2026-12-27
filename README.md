# ij-graph

Character-connection graphs for long, dense books — built event by event,
revealed page by page (or scene by scene).

Current dataset: **The Merchant of Venice** (public domain test bed,
[Project Gutenberg #1515](https://www.gutenberg.org/ebooks/1515)).
Target dataset: **Infinite Jest** (logged incrementally as the reader
progresses; nothing ahead of the reading position ever enters the repo).

## Layout

- `book/` — source texts. Public-domain texts are committed; copyrighted
  PDFs are gitignored.
- `data/` — the dataset (source of truth):
  - `meta.json` — source info and `max_revealed_seq` (the slider cap).
  - `characters.json` — canonical character registry; aliases are added
    only once the logged text itself establishes them.
  - `events.json` — one record per multi-character event. Character-pair
    edges and weights are *derived* at load time, never stored.
- `doc/protocol.md` — the logging and verification protocol. Read before
  adding data.
- `app/` — the Blood (`anomalyco/blood`) visualization app: `pkg/ui`
  Elm-style app, graph mesh via `View.tris`, browser target via
  `pkg/ui/web` (`wasm32-unknown-unknown` cdylib).

## Data model

An event is a first-class record (not a pairwise edge):

```json
{
  "id": "mov-e0001",
  "seq": 1.0,
  "label": "I.i",
  "type": "scene",
  "characters": ["antonio", "salerio", "solanio"],
  "description": "Antonio, Salerio and Solanio discuss his melancholy"
}
```

- `seq` — monotonic reading-order position. For the play: act/scene index
  with fractional increments for events within a scene. For Infinite Jest:
  the page (with fractional increments for multiple events per page).
- `label` — human display for the position (`"I.i"`, `"III.ii"`, `"p. 34"`).
- `type` — `scene`, `call`, `game`, `correspondence`, `recollection`,
  `trial`, `disguise` … free but kept small.
- Endnote events (Infinite Jest only): logged at the *referencing* page
  with `"endnote": true`; an endnote is in scope only if its reference
  marker appears inside the logged window.

## Renderer

Blood-only. Layout positions are computed once over the revealed graph and
kept stable; the position slider (`ui.kit.slider`) reveals nodes, adds
edges, and thickens lines by shared-event count. Runs fully offline as a
static site; data is compiled into the app at build time.
