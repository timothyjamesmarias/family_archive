class Transcription < ApplicationRecord
  belongs_to :artifact
  has_many :translations, dependent: :destroy

  # The text itself, edited with Lexxy. `transcription_text` is its plain
  # form, kept in step on save for search, snippets and embeds.
  has_rich_text :content

  validates :content, presence: true
  before_save { self[:transcription_text] = content.to_plain_text }

  # The draft is written by a job after the admin's page has already loaded;
  # this reloads any open admin page for the artifact when the text lands.
  after_save_commit -> { broadcast_refresh_to artifact, request_id: Turbo.current_request_id }

  # Vision and the old app give plain text: blank lines become paragraphs and
  # single newlines line breaks, so the editor opens it as written.
  def self.html_from(text)
    ApplicationController.helpers.simple_format(ERB::Util.html_escape(text.to_s), {}, sanitize: false)
  end

  def transcription_text=(text)
    self.content = self.class.html_from(text)
    super
  end
end
