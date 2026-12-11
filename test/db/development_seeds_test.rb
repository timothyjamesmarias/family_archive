require "test_helper"

class DevelopmentSeedsTest < ActiveSupport::TestCase
  SEEDS = Rails.root.join("db/seeds/development.rb")

  test "loading twice on an empty database leaves the same articles" do
    load SEEDS
    first = Article.order(:slug).pluck(:slug, :published_at)

    load SEEDS

    assert_equal first, Article.order(:slug).pluck(:slug, :published_at)
    assert_equal 13, Article.published.count
  end
end
