require "test_helper"

class ArticleTopicTest < ActiveSupport::TestCase
  def write_about(record)
    Article.create!(slug: "about-#{SecureRandom.hex(4)}", title: "T", topic: record)
  end

  test "a record an article is about cannot be deleted" do
    {
      Individual => Individual.create!(given_name: "Anna"),
      Family => Family.create!,
      Place => Place.create!(name: "Ellis Island")
    }.each do |model, record|
      write_about(record)

      assert_not record.destroy
      assert_match(/Cannot delete: 1 article is about this/, record.errors.full_messages.sole)
      assert model.exists?(record.id), "#{model} stays"
    end
  end

  test "an artifact an article is about keeps its files and embeds" do
    artifact = Artifact.create!(slug: "ledger", artifact_type: "LEDGER")
    artifact.files.create!(file_sequence: 1)
    Embed.build_for(kind: "artifact", embeddable_id: artifact.id).save!
    write_about(artifact)

    assert_not artifact.destroy
    assert_raises(ActiveRecord::RecordNotDestroyed) { artifact.destroy! }
    assert_equal 1, artifact.files.reload.count
    assert_equal 1, artifact.embeds.reload.count
  end

  test "without articles, records delete as before" do
    anna = Individual.create!(given_name: "Anna")
    artifact = Artifact.create!(slug: "ledger", artifact_type: "LEDGER")
    Embed.build_for(kind: "artifact", embeddable_id: artifact.id).save!

    assert anna.destroy
    assert Individual.with_deleted.find(anna.id).deleted?
    assert artifact.destroy
    assert_not Artifact.exists?(artifact.id)
    assert_equal 0, Embed.count
  end
end
