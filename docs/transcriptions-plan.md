# Automatic Transcription — Plan

Letters, documents and ledgers get a machine draft of their transcription
from Google Cloud Vision, on upload and on demand from the admin. Roadmap
entry: "Automatic transcription" in `docs/feature-roadmap.md`.

Status: built. How it works now, with diagrams, is in
`transcriptions-architecture.md`; this file keeps the decisions, what was
left out and what is still open.

## Decisions

- **Engine: Google Cloud Vision**, `DOCUMENT_TEXT_DETECTION`, over REST with
  an API key. It reads Latin-script handwriting in any language; AWS
  Textract reads handwriting in English only. A vision LLM reads cursive
  better but invents fluent text where it can't read, which a corrector
  can't see.
- **HTTP client: Faraday.** First outbound HTTP in the app, and the intended
  standard for later ones: JSON and `raise_error` middleware built in, and a
  test adapter, so no webmock.
- **The automatic path never overwrites.** Production has hand-written
  transcriptions. On upload a transcription is only created when none
  exists; only the admin button replaces one.
- **Replacing updates the row in place.** `create_transcription!` on a
  `has_one` destroys the old row, and its translations go with it.

## Pieces

Added after the first letters came back scrambled: both admin forms offer
**Handwritten** (the default, also used by the upload hook) or **Typed or
printed**. Tested on a real cursive letter, the handwriting hint kept lines
whole and in order where the default returned fragments; `languageHints:
["en"]`, `builtin/latest` and `legacy_layout` changed nothing or made it
worse. On typed text the hint cost almost nothing (identical on a clean
page, 7 against 5 word errors of 105 on a rough one).

1. **`GoogleVision`** (`app/models/google_vision.rb`) — the only class that
   knows HTTP. `#text_from(bytes)` posts
   `{requests: [{image: {content: <base64>}, features: [{type: "DOCUMENT_TEXT_DETECTION"}]}]}`
   to `https://vision.googleapis.com/v1/images:annotate`, the key in the
   `X-Goog-Api-Key` header (not `?key=`, which would put it in logged URLs
   and Faraday error messages), and returns
   `responses[0].fullTextAnnotation.text` (empty string when the page has no
   text: Vision answers `{"responses":[{}]}`). Vision reports per-image failures inside a 200, in
   `responses[0].error`; raise on it.
2. **`Artifact::Transcriber`** — for each image file in `file_sequence`
   order: open the blob, downscale to a JPEG in memory with vips
   (`ImageProcessing::Vips`, long edge capped — uploads can be 150 MB and a
   Vision request is capped near 10 MB), OCR it, join pages with a blank
   line, write `transcription_text`. In memory, not a stored variant: the
   development IAM user can't write to S3. Non-image files are skipped; an
   artifact with no text at all gets no transcription row
   (`transcription_text` is `null: false`, and an empty tab helps nobody).
3. **`TranscribeArtifactJob`** — `perform(artifact, replace: false)`;
   retries outages, dropped connections and 429s with backoff, but not
   other 4xx responses, which fail the same way each time and bill every
   page again; `discard_on ActiveJob::DeserializationError` (artifact
   deleted meanwhile). Failures are visible in `/admin/jobs`; no status
   column.
4. **Upload hook** — `Artifact::Uploader#upload` enqueues after its
   transaction block (blobs upload on commit, and the queue is a different
   database) when `artifact.type.written_record?` and the key is configured.
   `add_files` does not enqueue: it would have to replace, and replacing is
   the button's job.
5. **Admin button** — `resource :transcription` under `admin/artifacts`;
   `Admin::TranscriptionsController#create` enqueues with `replace: true`
   and answers with its notice alone (a Turbo Stream into `#flash`; a
   redirect without Turbo), refusing when the key is unset or the
   artifact isn't a written type. Shown for written types, with
   `data-turbo-confirm` when a transcription exists. The page reloads
   once, when the draft lands (a Turbo refresh broadcast on save), so the
   editor never shows the text from before the click.
6. **Backfill** — `/admin/transcription_backfill`
   (`Admin::TranscriptionBackfillsController`, linked under System in the
   admin nav): shows how many written artifacts lack a transcription and how
   many pages that is, and one button enqueues a job for each
   (`Artifact.untranscribed`). No `replace`, so it never overwrites. A
   second click while the first batch is running sends the same pages
   again and writes nothing new: the transcriber looks for a transcription
   again before writing, and `transcriptions.artifact_id` is unique. Stands
   in for the thumbnail backfill page the
   Active Storage migration removed.
7. **Editing** — the admin artifact page edits the transcription with Lexxy
   (`Admin::Artifacts::TranscriptionComponent`; attachments, tables and code
   turned off) for written types, and for any artifact that already has
   one. `PATCH` saves onto the existing row, so translations survive;
   `DELETE` removes it, translations included, behind a confirm.
   The text is Action Text (`Transcription has_rich_text :content`).
   `transcription_text` stays as its plain form, rewritten on every save,
   so search, list snippets and article embeds read it as before; assigning
   it (Vision, tests) turns plain text into paragraphs and line breaks. The
   readers render the rich text inside `.prose-transcription`, which keeps
   the drawn paragraph. `CopyTranscriptionsIntoRichText` gave existing rows
   their rich text.
8. **Config** — `GOOGLE_VISION_API_KEY`: sops via
   `nixos-server/apps/personal/family-archive.nix` in production, `.env`
   locally. Unset means the upload hook stays quiet, so development and
   test never call out by accident. Restrict the key to the Cloud Vision
   API in the Google console.

## Tests

- `GoogleVision`: Faraday's test adapter — a text response, an empty page,
  an in-body error, server and client failures, no key inside an error.
- `Artifact::Transcriber`: a fake OCR object injected — joins pages in
  sequence order, skips non-images, creates when absent, leaves an existing
  transcription alone without `replace`, keeps translations with it, and
  doesn't double a transcription written while it was at OCR.
- `TranscribeArtifactJob`: an outage is retried, a rejected request is not.
- `Transcription`: plain text in becomes paragraphs, the plain column
  follows the rich text.
- Uploader: enqueues for a letter, not for a photo, not without a key.
- Integration: the button, the editor's save and remove, and the backfill
  page, each admin-gated.

## Not in this plan

- PDFs — Vision needs `files:annotate` for them. Add when one is uploaded.
- Audio and video — speech-to-text is a different API and feature.
- Other languages' handwriting — the handwritten choice sends the English
  hint `en-t-i0-handwrit` (`GoogleVision::LANGUAGE_HINTS`). A hand in
  another language needs its own entry and a way to pick it.
- Paragraph structure — `Transcription.html_from` makes a paragraph per
  blank line and Vision's text has single newlines, so each page arrives
  as one paragraph of line breaks. Rebuilding
  paragraphs from Vision's block structure waits on seeing real output.

## Open

- **Drafts are public the moment they're written.** The admin artifact page
  now edits and removes a transcription (piece 7), so a bad draft can be
  fixed, but nothing holds it back for review first. A draft/published
  state would need a column and a design decision for the public reader.

## Before code

Confirm the key works and the Vision API is enabled on its project:

```sh
curl -s "https://vision.googleapis.com/v1/images:annotate" \
  -H "X-Goog-Api-Key: $GOOGLE_VISION_API_KEY" \
  -H 'Content-Type: application/json' \
  -d "{\"requests\":[{\"image\":{\"content\":\"$(base64 -i scan.jpg)\"},\"features\":[{\"type\":\"DOCUMENT_TEXT_DETECTION\"}]}]}" \
  | jq -r '.responses[0].fullTextAnnotation.text // .'
```

Run it on a handful of real scans — a typed document, a ledger page, a
handwritten letter — before building anything. (Done: the key works and a
real call returned text.)
