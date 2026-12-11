class Article < ApplicationRecord
  SLUG_PATTERN = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/
  # What an article can be about; each includes ArticleTopic.
  TOPIC_TYPES = %w[Individual Family Place Artifact].freeze

  has_rich_text :content
  has_many :embeds, as: :owner
  # The one record the article is about; everything else it mentions is an embed.
  belongs_to :topic, polymorphic: true, optional: true
  after_save :sync_embeds
  after_destroy { embeds.each { it.release_from(self) } }

  validates :title, presence: true
  validates :slug, presence: true, uniqueness: true,
                   format: { with: SLUG_PATTERN, message: "use lowercase letters, numbers and hyphens only" }
  validates :topic_type, inclusion: { in: TOPIC_TYPES }, allow_nil: true
  # An optional belongs_to accepts a dangling id. Checked only on change, so a
  # topic soft-deleted since doesn't block saving the article.
  validate :topic_exists, if: -> { will_save_change_to_topic_id? || will_save_change_to_topic_type? }

  # Must match the published? getter, or an article published at exactly `now`
  # is listed but 404s when opened.
  scope :published, -> { where(published_at: ..Time.current) }
  scope :drafts, -> { where(published_at: nil).or(where(published_at: Time.current..)) }

  def published?
    published_at.present? && published_at <= Time.current
  end

  def draft?
    !published?
  end

  def publish!
    update!(published_at: Time.current)
  end

  def unpublish!
    update!(published_at: nil)
  end

  # The admin picker's value: type and id together, e.g. "Individual:12".
  def topic_key
    "#{topic_type}:#{topic_id}" if topic
  end

  # Blank or an unknown type clears the topic.
  def topic_key=(value)
    type, id = value.to_s.split(":", 2)
    if TOPIC_TYPES.include?(type) && id.present?
      self.topic_type = type
      self.topic_id = id
    else
      self.topic = nil
    end
  end

  private

  def topic_exists
    return if topic_id.nil? || !TOPIC_TYPES.include?(topic_type)

    errors.add(:topic, "not found") unless topic
  end

  # Claims embeds the body references and releases the ones edited out, so the
  # embeds table holds exactly what articles show.
  # ponytail: an embed inserted into a new article that is never saved stays
  # ownerless; sweep `Embed.where(owner: nil)` by age if those pile up.
  def sync_embeds
    referenced = Array(content.body&.attachables).grep(Embed).map(&:id)
    embeds.where.not(id: referenced).each { it.release_from(self) }
    Embed.where(id: referenced, owner: nil).update_all(owner_type: self.class.name, owner_id: id)
  end
end
