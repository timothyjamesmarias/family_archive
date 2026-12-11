require "test_helper"

class ArticleTopicsTest < ActionDispatch::IntegrationTest
  setup do
    @admin = create_admin
    @anna = Individual.create!(given_name: "Anna", surname: "Gale")
  end

  test "the article form sets and clears a topic" do
    sign_in @admin
    article = Article.create!(slug: "anna", title: "Anna")

    get edit_admin_article_path(article)
    assert_select "select[name='article[topic_key]'] option[value='']", "No topic"
    assert_select "select[name='article[topic_key]'] optgroup[label=People] option[value='Individual:#{@anna.id}']", "Anna Gale"

    patch admin_article_path(article), params: { article: { topic_key: "Individual:#{@anna.id}" } }
    assert_equal @anna, article.reload.topic
    follow_redirect!
    assert_select "a[href='#{admin_individual_path(@anna)}']", "Anna Gale · Individual"

    patch admin_article_path(article), params: { article: { topic_key: "" } }
    assert_nil article.reload.topic
  end

  test "deleting a topic from its admin page is refused with the reason" do
    sign_in @admin
    [
      @anna, Family.create!, Place.create!(name: "Ellis Island"),
      Artifact.create!(slug: "ledger", artifact_type: "LEDGER")
    ].each do |record|
      Article.create!(slug: "about-#{SecureRandom.hex(4)}", title: "T", topic: record)
      page = polymorphic_path([ :admin, record ])

      delete page
      assert_redirected_to page
      follow_redirect!
      assert_select "[data-testid=flash-alert]", /Cannot delete: 1 article is about this/
      assert record.class.exists?(record.id)
    end
  end

  test "the tree's delete dialog shows the reason" do
    sign_in @admin
    Article.create!(slug: "anna", title: "Anna", topic: @anna)

    get delete_family_tree_person_path(@anna, return_to: family_tree_path(edit: 1))

    assert_select ".message-error", text: /1 article is about this individual/
    assert_select "button", text: "Delete", count: 0
  end
end
