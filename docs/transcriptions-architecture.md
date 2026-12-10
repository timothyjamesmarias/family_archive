# Transcriptions — Architecture

Mermaid diagrams of how a transcription is drafted, stored and shown, as
the code is today. `transcriptions-plan.md` holds the decisions and what was
left out; this file holds the mechanism.

Each diagram names the files it draws in a "Depends on" line. A change to
one of those files is the cue to check the picture still holds; a change
that leaves the picture true needs no edit here.

## Drafting a transcription

Three triggers enqueue the same job. Only the admin button passes
`replace: true`; the other two never touch an existing transcription, which
is what protects the hand-written ones.

Depends on: `app/models/artifact/uploader.rb`,
`app/controllers/admin/transcriptions_controller.rb`,
`app/controllers/admin/transcription_backfills_controller.rb`,
`app/jobs/transcribe_artifact_job.rb`, `app/models/artifact/transcriber.rb`,
`app/models/google_vision.rb`.

```mermaid
flowchart TD
    UP["Artifact::Uploader#upload<br>written type, key set,<br>after its transaction"] -->|"artifact"| JOB
    BTN["Transcribe button<br>POST /admin/artifacts/:id/transcription"] -->|"artifact, replace: true,<br>writing: handwritten or print"| JOB
    BF["Backfill page<br>POST /admin/transcription_backfill"] -->|"each Artifact.untranscribed,<br>writing: handwritten or print"| JOB

    JOB["TranscribeArtifactJob<br>retries outages and 429s, not other 4xx;<br>discarded if the artifact is gone"] --> SKIP

    subgraph T["Artifact::Transcriber"]
        direction TB
        SKIP{"has a transcription<br>and no replace?"}
        PAGES["each image file, in file_sequence:<br>open the blob, downscale to a JPEG<br>in memory (vips, 3000px long edge)"]
        JOIN["join the page texts<br>with a blank line"]
        SKIP -->|"no"| PAGES --> JOIN
    end

    SKIP -->|"yes"| STOP["stop, nothing written"]
    PAGES <-->|"JPEG bytes / page text"| GV["GoogleVision#text_from"]
    GV <-->|"POST v1/images:annotate<br>key in the X-Goog-Api-Key header;<br>handwriting hint unless print"| API[("Cloud Vision")]
    JOIN -->|"blank"| NONE["no row written"]
    JOIN -->|"text"| AGAIN{"look again:<br>has a transcription<br>and no replace?"}
    AGAIN -->|"yes"| STOP
    AGAIN -->|"no"| W["transcription_text = text<br>on the existing row, or a new one"]
```

Four details the arrows carry:

- `writing` is the admin's choice on both forms, and handwritten when
  nothing chose (the upload hook). Handwritten sends Vision the hint
  `en-t-i0-handwrit`: without it the lines of a cursive page come back in
  fragments and out of order, and with it a typed page reads nearly the
  same, so it is the default. Print sends no hint.

- The second look exists because OCR takes seconds: another job or an admin
  can write a transcription meanwhile. `transcriptions.artifact_id` is
  unique, so a writer that still slips in between the look and the insert
  is caught and the write looks once more.

- The upload hook enqueues after the transaction block because blobs upload
  on commit and the queue is a separate database.
- A replace updates the existing row. `create_transcription!` on the
  `has_one` would destroy it, and its translations with it.

## One text, two forms

The rich text is the source. The plain column is rewritten from it before
every save, so the readers of plain text never see markup and never go
stale. Plain text coming in (a Vision draft) is turned into rich text first,
so both writers end at the same place.

Depends on: `app/models/transcription.rb`,
`app/components/admin/artifacts/transcription_component.html.erb`,
`app/views/admin/artifacts/show.html.erb`,
`app/controllers/admin/transcriptions_controller.rb`,
`app/views/artifacts/_reader.html.erb`,
`app/views/artifacts/_audio_reader.html.erb`,
`app/models/artifact/browse.rb`, `app/views/artifacts/index.html.erb`,
`app/components/embeds/artifact_component.rb`.

```mermaid
flowchart LR
    V["Artifact::Transcriber<br>plain text"] -->|"transcription_text="| CONV["Transcription.html_from<br>blank line → paragraph,<br>newline → line break,<br>markup escaped"]
    L["Admin artifact page<br>Lexxy editor, no attachments,<br>tables or code"] -->|"PATCH content (HTML)"| C
    CONV --> C
    C -.->|"saved: Turbo page refresh<br>over Action Cable"| L

    subgraph TR["Transcription"]
        direction TB
        C["content<br>Action Text, the source"]
        P["transcription_text<br>plain, rewritten before every save"]
        C -->|"to_plain_text"| P
    end

    C -->|"sanitized HTML<br>inside .prose-transcription"| RD["public readers<br>written and audio"]
    P --> S["Artifact::Browse search (ILIKE)"]
    P --> SN["list row snippet"]
    P --> E["article embed"]
```

The admin page's Remove button deletes the row, translations included.
A save with no text is refused.

The dotted arrow is why the editor fills in by itself: the Transcribe
button only enqueues, so its redirect renders before the job has written
anything. The admin artifact page subscribes to its artifact
(`turbo_stream_from`), and every transcription save broadcasts a refresh
to it. The refresh replaces the page rather than morphing it, because
Lexxy has to be rebuilt to show new text; an edit not yet saved in an
open editor is lost to it. Jobs broadcast from their own process, which
is what Solid Cable is for, in development as in production.
