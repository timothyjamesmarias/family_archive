# Article Topics and Dev Seeds — Plan

An article can be about one person, family, place or artifact, and
development gets seeded articles to build against. This is the first link in
the web of records around `Individual` and `Place`; it prepares the
roadmap's Biographies and Interactive maps without building either.

Status: built.

## Decisions

- **`Individual` is the genealogical person and nothing else**: identity,
  sex, events, family edges. It holds no feature's content, state or
  assembly logic. A new column belongs on it only if it is true of the
  person whichever features exist. `Place` is the same for a location:
  its identity and coordinates.
- **Three layers.** Records hold facts (`Individual`, `Place`, `Article`,
  `Artifact`). Links are rows relating two records (an article's topic, an
  embed). Read models are non-database objects that follow the links and
  hand a surface what it needs, as `Artifact::ReaderState` and
  `Individual::Editor` already do. Features reference `Individual`; it
  declares the reverse association and no more.
- **Topic is a polymorphic pair on `articles`** (`topic_type`, `topic_id`),
  the pattern `embeds` uses for `embeddable` and `owner`. One column per
  type would need a migration per new type; a join table answers a question
  nobody has asked.
- **One "about", many "mentions".** The topic is the single thing an article
  is about. Everything else it refers to is an `Embed` row, so the
  many-to-many case is already stored.
- **Allowed topic types: `Individual`, `Family`, `Place` and `Artifact`.**
  A list on `Article`, like `Embed::KINDS`.
- **No uniqueness.** A record can be the topic of several articles. Topic
  is the index of articles about a record; it does not say which one is a
  person's biography (see Open).
- **Deleting a topic is refused**, with a message naming the reason.
  Authored content about a record blocks its delete; incidental mentions
  (embeds, later photo tags) go with the record. An artifact's embeds still
  go with it, as today; an article about it blocks.
- **Imports never delete.** The importer leaves a missing person alone and
  a deleted person deleted. The import risk is a file that renumbers ids,
  which duplicates people and strands their articles on the old rows. This
  plan only detects it, with a warning; the repair is a later plan
  (see Left out).
- **Seeds are development-only, additive and idempotent**, layered on a
  production pull and marked by a `seed-` slug prefix. They grow with each
  feature; this plan seeds articles only.
- **Nothing public changes.** Showing a topic on the public site waits for
  its page in the design project.

## Pieces

1. **Migration.** `add_reference :articles, :topic, polymorphic: true,
   null: true, index: true`.

2. **`Article`.** `TOPIC_TYPES = %w[Individual Family Place Artifact]`;
   `belongs_to :topic, polymorphic: true, optional: true`; `topic_type`
   validated against the list; a set `topic_id` whose record cannot be
   found is an error, since an optional `belongs_to` accepts a dangling id.
   Checked only when the topic changes, so an article whose topic was
   soft-deleted since (it reads as no topic) still saves.

3. **`ArticleTopic` concern**, included by the four topic models. It
   declares `has_many :articles, as: :topic` and overrides `destroy` to
   refuse (add an error, return false) while articles exist, then `super`.
   - One guard for all four, because Rails' `restrict_with_error` cannot
     be: `SoftDeletable#destroy` runs no destroy callbacks, so `dependent:`
     options never fire on individuals or families. Include it after
     `SoftDeletable` so the refusal runs first.
   - Refusing in `destroy` also runs before an artifact's files and embeds
     are touched.

4. **Delete paths report the refusal.**
   - `Individual::Editor#can_delete` gains the same reason, in the style of
     its existing ones ("Cannot delete: …"). The tree's delete dialog
     already renders that reason, and `soft_delete` already raises on it.
   - The admin `destroy` actions for individuals, families, places and
     artifacts check the result and redirect back with the record's error
     in the admin's flash. Today all four assume success, and the
     artifacts one calls `destroy!`, which would raise.

5. **Admin topic picker.** One native `<select>` on the article form with a
   blank "No topic" option and four optgroups: People, Families, Places and
   Artifacts. Each value names type and id together (`Individual:12`);
   `Article#topic_key=` parses it against `TOPIC_TYPES`, and blank or
   unknown clears the topic. Options come from `Artifact::MenuSearch`,
   which exists, and new `Individual::MenuSearch`, `Family::MenuSearch` and
   `Place::MenuSearch` with the same `[label, id]` contract, so a later
   embed kind can reuse them. A person's label carries birth and death
   years when known, since names repeat across generations; a family's is
   its parents' names. The admin article page shows the topic as a row
   linking to its admin page.
   `ponytail:` a plain dropdown, about 190 options on today's data and
   growing with every artifact; move to the embed dialog's filtered
   listbox when it gets unwieldy.

6. **Import warning.** `Gedcom::Importer` fills its unused `warnings` array
   when people from earlier imports (`last_imported_at` set) are not in
   this file: "N people from earlier imports are not in this file".
   `admin/gedcom_imports/show` renders warnings; today it renders only
   counts and errors.

7. **Seeds.** `db/seeds/development.rb`, loaded from `db/seeds.rb` in
   development only (`db/seeds.rb` also runs in production).
   - About 15 articles with `seed-` slugs and hand-written bodies, no
     Faker: 13 published across a spread of dates, so the public index (12
     a page) has a second page; one draft; one scheduled.
   - Most have an excerpt, a few do not.
   - Some embed an existing browsable artifact and some take an existing
     individual, family or artifact as topic. Both are skipped when the
     database has none, so the file runs on a fresh checkout as well as on
     a production pull.
   - An article whose slug exists is left alone. To refresh, destroy the
     `seed-` articles and run it again.
   - `bin/pull-prod` loads this file at the end, by path, so a pull does
     not also add the development admin account to the copy.

8. **Docs, in the same change.** `CLAUDE.md` gains the `Individual`
   boundary and the topic link under Architecture Notes, and a sentence
   about seeds under Production data. This file's status becomes "built".

## Tests

- `article_test`: a topic can be each of the four types; another type or
  a missing record is refused; an article whose individual was soft-deleted
  reads as having no topic.
- Model tests: destroying a record that is a topic is refused for each of
  the four types and leaves it intact, an artifact's files and embeds
  included; without articles it deletes as before.
- `individual_editor_test`: `can_delete` refuses a topic with its reason;
  `soft_delete` raises.
- Integration: the admin article form sets and clears a topic; deleting a
  topic from each of the four admin pages is refused with the message; the
  tree's delete dialog shows the reason.
- `gedcom_importer_test`: the warning appears when earlier-imported people
  are missing and not when the same file is imported twice.
- Seeds: loading the file twice on an empty database raises nothing and
  leaves the same articles.

## Left out

- Showing a topic on any public page.
- `Individual::Profile` and `Place::Profile` read models, and person or
  place embed kinds (cards). They arrive with the first surface that needs
  them.
- A link between a person and a portrait photo.
- Seeds for places, biographies, written artifacts and transcriptions.
- Merging or aliasing places. The importer dedupes on the exact lowercased
  string, so maps will need it; production has no places yet.
- Restoring a soft-deleted person. Nothing in the app does.
- Repairing a renumbered import. The intended direction is for the import
  to merge a renumbered person into the existing one automatically, with
  an admin screen to override a wrong match. That is its own plan: how
  people are matched, what a merge re-points (family members, events,
  topics, embeds), and the override screen. Until then the warning is the
  only signal.

## Open

- **What a biography is.** Undecided, and not part of this implementation:
  build no biography model, contract or article index here. Two directions:
  - its own model with an enforced contract (what every biography must
    have, one per person); or
  - no separate model, and a smarter interlinking and index of the
    articles about a person or topic.

  Topic holds either way. Under the first it lists the other articles
  about the person; under the second it is the index. Which article a card
  or a tree link points at waits on this.
