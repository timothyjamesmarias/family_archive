require "test_helper"

class ArtifactTranscriberTest < ActiveSupport::TestCase
  # Reads each page's bytes back as its text.
  class EchoOcr
    def text_from(bytes) = bytes
  end

  def artifact_with(*pages)
    artifact = Artifact.create!(slug: SecureRandom.hex(4), artifact_type: "LETTER")
    pages.each_with_index do |(text, content_type), index|
      artifact.files.create!(file_sequence: index + 1).file.attach(
        io: StringIO.new(text), filename: "page#{index + 1}", content_type: content_type, identify: false
      )
    end
    artifact.reload
  end

  # libvips isn't required in test; the downscale is the one step skipped.
  def transcriber
    Artifact::Transcriber.new(ocr: EchoOcr.new).tap do |transcriber|
      transcriber.define_singleton_method(:page_image) { |file| file.file.download }
    end
  end

  test "joins image pages in sequence order with a blank line, skipping other files" do
    artifact = artifact_with([ "First page", "image/jpeg" ], [ "not a scan", "application/pdf" ], [ "Second page", "image/png" ])
    artifact.files.first.update!(file_sequence: 9)

    transcriber.transcribe(artifact.reload)

    assert_equal "Second page\n\nFirst page", artifact.reload.transcription.transcription_text
  end

  test "an artifact with no text gets no transcription" do
    artifact = artifact_with([ "", "image/jpeg" ])

    transcriber.transcribe(artifact)

    assert_nil artifact.reload.transcription
  end

  test "leaves an existing transcription alone without replace" do
    artifact = artifact_with([ "Machine text", "image/jpeg" ])
    artifact.create_transcription!(transcription_text: "Hand-written")

    transcriber.transcribe(artifact)

    assert_equal "Hand-written", artifact.reload.transcription.transcription_text
  end

  test "replacing updates the row in place and keeps its translations" do
    artifact = artifact_with([ "Machine text", "image/jpeg" ])
    existing = artifact.create_transcription!(transcription_text: "Old")
    translation = existing.translations.create!(translated_text: "Alt", target_language: "en")

    transcriber.transcribe(artifact, replace: true)

    assert_equal existing.id, artifact.reload.transcription.id
    assert_equal "Machine text", artifact.transcription.transcription_text
    assert Translation.exists?(translation.id)
  end
end
