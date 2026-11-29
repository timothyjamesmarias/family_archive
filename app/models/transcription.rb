class Transcription < ApplicationRecord
  belongs_to :artifact
  has_many :translations, dependent: :destroy

  # A textarea submits CRLF, and the public reader splits paragraphs on blank
  # lines made of bare newlines.
  normalizes :transcription_text, with: ->(text) { text.gsub("\r\n", "\n").strip }

  validates :transcription_text, presence: true
end
