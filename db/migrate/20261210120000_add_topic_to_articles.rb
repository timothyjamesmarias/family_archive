class AddTopicToArticles < ActiveRecord::Migration[8.1]
  def change
    add_reference :articles, :topic, polymorphic: true, null: true, index: true
  end
end
