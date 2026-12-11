# Development content to build against, layered on a production pull or a
# fresh checkout. Additive and idempotent: an article whose slug exists is
# left alone, so to refresh, destroy the seed- articles and run this again.
# Topics and embeds use whatever people, families and artifacts exist, and
# are skipped when there are none.

people = Individual.order(:id).limit(3).to_a
families = Family.order(:id).limit(2).to_a
artifacts = Artifact.browsable.order(:id).limit(4).to_a

embed_html = lambda do |artifact|
  embed = Embed.build_for(kind: "artifact", embeddable_id: artifact.id).tap(&:save!)
  %(<action-text-attachment sgid="#{embed.attachable_sgid}" content-type="#{embed.attachable_content_type}"></action-text-attachment>)
end

# published: days ago; nil is a draft, negative is scheduled.
articles = [
  { slug: "seed-the-farm-on-the-ridge", title: "The Farm on the Ridge", published: 400, topic: families[0],
    excerpt: "How a quarter section of rocky ground fed four generations.",
    body: "<p>The deed is dated in the spring, signed with a careful hand and witnessed by two neighbours. The ground was poor, but the spring never failed, and that was enough.</p><p>Every generation added a building and none ever took one down, so the yard reads like a timeline.</p>" },
  { slug: "seed-letters-home", title: "Letters Home", published: 380, embed: artifacts[0],
    excerpt: "A bundle of letters, tied with string, found in a hatbox.",
    body: "<p>Most of the letters are about the weather and the price of feed. A few are about everything else.</p>" },
  { slug: "seed-a-wedding-in-june", title: "A Wedding in June", published: 350, topic: people[0],
    excerpt: "The only photograph from the day, and what it leaves out.",
    body: "<p>The photograph was taken outside the church after the service. Nobody is smiling, which was the custom, but the groom's hat is crooked.</p>" },
  { slug: "seed-the-ledger", title: "The Ledger", published: 320, topic: artifacts[1], embed: artifacts[1],
    body: "<p>Columns of eggs sold, flour bought and debts settled, kept in pencil for eleven years. The handwriting changes halfway through.</p>" },
  { slug: "seed-crossing-over", title: "Crossing Over", published: 290,
    excerpt: "The passage, as far as the records tell it.",
    body: "<p>The manifest lists a trunk, two adults and three children. It does not list the reason they left, and nobody who knew wrote it down.</p>" },
  { slug: "seed-the-schoolhouse", title: "The Schoolhouse", published: 260, topic: people[1],
    excerpt: "One room, eight grades and a stove that smoked.",
    body: "<p>The teacher boarded with a different family each term. Report cards survive for three of the children; the fourth apparently hid his.</p>" },
  { slug: "seed-recipes-in-the-margins", title: "Recipes in the Margins", published: 230, embed: artifacts[2],
    body: "<p>The cookbook was a gift, but the recipes worth keeping are the ones written into its margins and on the backs of envelopes tucked between its pages.</p>" },
  { slug: "seed-the-flood-year", title: "The Flood Year", published: 200,
    excerpt: "The river came up in March and stayed until May.",
    body: "<p>The family moved the animals to the high pasture and themselves to the hayloft. A neighbour's diary records that they kept the stove going the whole time.</p>" },
  { slug: "seed-two-brothers", title: "Two Brothers", published: 170, topic: families[1],
    excerpt: "One stayed and one went west; both kept writing.",
    body: "<p>Their letters cross in the mail for thirty years. Neither ever quite answers the other's questions.</p>" },
  { slug: "seed-the-portrait", title: "The Portrait", published: 140, topic: artifacts[3], embed: artifacts[3],
    excerpt: "A studio portrait, hand-tinted, with the photographer's stamp on the back.",
    body: "<p>The stamp gives a town and a street but no date. The dress narrows it to a decade.</p>" },
  { slug: "seed-church-records", title: "What the Church Records Say", published: 110,
    excerpt: "Baptisms, marriages and burials, in three languages.",
    body: "<p>The parish books switch language twice in forty years, and the spelling of the family name changes with them.</p>" },
  { slug: "seed-the-new-house", title: "The New House", published: 80, topic: people[2],
    body: "<p>Built the year after the fire, on the old foundation, by the same hands. The kitchen faces east because the old one did.</p>" },
  { slug: "seed-sorting-the-attic", title: "Sorting the Attic", published: 30, embed: artifacts[0],
    excerpt: "Where most of this archive came from.",
    body: "<p>Three boxes of papers, two of photographs, and one of things nobody could identify. This is a note on how they were sorted.</p>" },
  { slug: "seed-draft-unfinished-story", title: "An Unfinished Story", published: nil,
    excerpt: "A draft, not yet published.",
    body: "<p>Notes toward an article: dates to check, a name to confirm, a photograph to find.</p>" },
  { slug: "seed-scheduled-anniversary", title: "An Anniversary", published: -30,
    excerpt: "Scheduled to publish next month.",
    body: "<p>Written ahead of the date it marks.</p>" }
]

articles.each do |attributes|
  next if Article.exists?(slug: attributes[:slug])

  embed = attributes[:embed] ? embed_html.call(attributes[:embed]) : ""
  Article.create!(
    slug: attributes[:slug],
    title: attributes[:title],
    excerpt: attributes[:excerpt],
    published_at: attributes[:published]&.days&.ago,
    topic: attributes[:topic],
    content: attributes[:body] + embed
  )
end
