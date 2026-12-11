# A record an article can be about. Authored content blocks the record's
# delete; incidental mentions (embeds) still go with it.
#
# Guarded in #destroy rather than with `dependent: :restrict_with_error`:
# SoftDeletable#destroy runs no destroy callbacks, so `dependent:` never fires
# on individuals or families. Include after SoftDeletable so this runs first.
module ArticleTopic
  extend ActiveSupport::Concern

  included do
    has_many :articles, as: :topic
  end

  def destroy
    reason = delete_refusal
    return super unless reason

    errors.add(:base, reason)
    false
  end

  # Why this record cannot be deleted, or nil when it can.
  def delete_refusal
    count = articles.count
    return if count.zero?

    "Cannot delete: #{count} #{count == 1 ? "article is" : "articles are"} about this #{model_name.human.downcase}"
  end
end
