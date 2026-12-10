require "test_helper"

class TranscriptionTest < ActiveSupport::TestCase
  def artifact
    Artifact.create!(slug: SecureRandom.hex(4), artifact_type: "LETTER")
  end

  test "plain text becomes paragraphs and line breaks, with markup escaped" do
    transcription = artifact.create_transcription!(transcription_text: "Dear Anna,\nI <3 you.\n\nJosef")

    html = transcription.content.body.to_html
    assert_equal 2, html.scan("<p>").size
    assert_includes html, "<br>"
    assert_includes html, "&lt;3"
  end

  test "the plain column follows the rich text" do
    transcription = artifact.create_transcription!(transcription_text: "Draft")

    transcription.update!(content: "<p>Dear <em>Anna</em>,</p><p>Josef</p>")

    assert_equal "Dear Anna,\n\nJosef", transcription.reload.transcription_text
  end

  test "saving refreshes the pages watching its artifact" do
    letter = artifact

    assert_turbo_stream_broadcasts(letter, count: 1) { letter.create_transcription!(transcription_text: "Draft") }
    assert_turbo_stream_broadcasts(letter, count: 1) { letter.transcription.update!(content: "<p>Read</p>") }
  end

  test "formatting alone is not a transcription" do
    assert_not artifact.build_transcription(content: "<p><br></p>").valid?
  end
end
