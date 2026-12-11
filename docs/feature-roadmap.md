# Feature Roadmap

The features the original app set out to build (its `docs/overview.md` and
decision log), restated against what this port has today. The earlier plans
in this folder (`*-plan.md`) are finished or in flight; this document is
where the next ones start. Each feature gets its own plan and a page in the
design project ("Archive Pages") before code; nothing below prescribes how.

## Status of the original feature list

| Feature | State |
|---|---|
| Artifact management (upload, types, files, thumbnails) | Done |
| Photo annotation | Done (admin editor + public overlay) |
| Articles with embedded artifacts | Working, unstyled: Lexxy editor and an embed registry; the public embed isn't designed yet |
| Family tree builder, GEDCOM import | Done (server-rendered, edit mode) |
| Transcriptions, translations, commentary | Half: schema and public reader tabs exist; transcriptions are edited on the admin artifact page, translations and commentary have no admin editing |
| Search | Placeholder route only (`/search`, `SearchesController`) |
| Automatic transcription | Working: Cloud Vision drafts for image files, on upload, from the admin button and by admin backfill; no PDFs yet (`transcriptions-plan.md`) |
| Biographies | Not started |
| Interactive maps | Not started; `places` has lat/long columns but no rows |
| Quick scan (camera upload) | Dropped: documents are scanned on a flatbed and uploaded from a PC |

## What each one means

- **Transcription, translation, commentary editing.** Admins can write and
  correct the text the public reader already displays. Production has two
  transcriptions and no translations or commentary (December 2026).
- **Search.** Query scanned documents and genealogical records from the
  public site: artifacts, articles, people, places.
- **Automatic transcription.** Uploaded documents, letters and ledgers get a
  machine draft of their transcription for an admin to correct.
- **Biographies.** Written life stories of family members, published on the
  public site and reachable from the tree.
- **Interactive maps.** People, places and narrative journeys across time.
  Production has no places: the imported GEDCOM carries no `PLAC` tags.
