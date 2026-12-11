require "test_helper"

class ArticleTest < ActiveSupport::TestCase
  def article(published_at:)
    Article.create!(slug: "a-#{SecureRandom.hex(4)}", title: "T", content: "<p>x</p>",
      published_at: published_at)
  end

  test "published gate matches the published scope" do
    live = article(published_at: 1.hour.ago)
    scheduled = article(published_at: 1.hour.from_now)
    draft = article(published_at: nil)

    assert live.published?
    assert_not scheduled.published?
    assert_not draft.published?
    assert_equal [ live.id ], Article.published.ids
  end

  test "rejects slugs that are not lowercase-hyphen" do
    article = Article.new(slug: "Not Valid!", title: "T", content: "")

    assert_not article.valid?
    assert article.errors[:slug].any?
  end

  test "publish! and unpublish! toggle visibility" do
    draft = article(published_at: nil)

    draft.publish!
    assert draft.reload.published?

    draft.unpublish!
    assert_not draft.reload.published?
  end

  test "a topic can be a person, family, place or artifact" do
    [
      Individual.create!(given_name: "Anna"),
      Family.create!,
      Place.create!(name: "Ellis Island"),
      Artifact.create!(slug: "ledger", artifact_type: "LEDGER")
    ].each do |record|
      article = Article.create!(slug: "about-#{SecureRandom.hex(4)}", title: "T", topic_key: "#{record.class.name}:#{record.id}")

      assert_equal record, article.reload.topic
    end
  end

  test "refuses another type or a missing record, and clears on blank" do
    user = create_admin
    assert_not Article.new(slug: "a", title: "T", topic: user).valid?
    assert_not Article.new(slug: "a", title: "T", topic_type: "Individual", topic_id: 0).valid?

    article = Article.new(slug: "a", title: "T", topic_key: "User:#{user.id}")
    assert_nil article.topic

    article.topic_key = ""
    assert_nil article.topic_type
  end

  test "an article whose person was soft-deleted reads as having no topic" do
    anna = Individual.create!(given_name: "Anna")
    article = Article.create!(slug: "a", title: "T", topic: anna)

    anna.update!(deleted_at: Time.current)

    assert_nil article.reload.topic
    assert article.update(title: "Still saves")
  end
end
