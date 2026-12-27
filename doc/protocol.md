# Logging and verification protocol

The dataset is built in batches. A batch is proposed, verified, reviewed by
the reader, and only then committed. Nothing bypasses this.

## Scope rules (the hard boundary)

1. **The only source is the provided text.** For the current book, the text
   committed under `book/`. For Infinite Jest: the cumulative PDF currently
   in `book/` (gitignored). The logger (the agent) never adds, fills in, or
   "remembers" events from its own knowledge of the book.
2. **The window.** A logging session covers a stated window (e.g. "pages
   101–200" or "Act II"). Events are extracted *only* from inside the
   window. Scenes straddling a window edge are flagged `pending` and
   finalized in the next batch.
3. **Endnote rule (Infinite Jest).** An endnote event is in scope only if
   its reference marker appears inside the window. It is logged at the
   referencing page with `"endnote": true`.
4. **Position attribution.** `seq` is where the event is *narrated*
   (reading order), not where it happens in story time. Recounted past
   events use `type: "recollection"`.
5. **Character registry.** `characters.json` grows only with names and
   aliases the logged text has established. Never pre-populate from outside
   knowledge — late identity reveals are spoilers, and aliases are gated.

## Verification passes (every batch, in order)

- **Pass 1 — mechanical:** every event's `seq` is within the window cap.
  No exceptions, ever.
- **Pass 2 — leak check:** every description and character reference must
  be traceable to text inside the window. Anything that cannot be pointed
  at in the source text is removed, however plausible.
- **Pass 3 — reader review:** the reader reviews the diff before it is
  committed. The batch does not merge without this.

## Slider cap

`max_revealed_seq` in `data/meta.json` advances only when the reader
confirms they have read further. The visualization hard-caps at this value.

## Batch mechanics

- Events append to `data/events.json` (`events` array); new characters
  append to `data/characters.json`.
- Each batch is one commit with a message naming the window.
- Descriptions stay terse and present-tense; they are displayed in the UI
  behind a click (spoiler speed-bump).
