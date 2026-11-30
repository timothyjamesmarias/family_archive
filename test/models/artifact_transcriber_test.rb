require "test_helper"
require "vips"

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

  # The downscale has its own test; the rest read their pages as text.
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

  # Describes the image it was sent: its width and its top-left pixel.
  class DescribingOcr
    def text_from(bytes)
      image = Vips::Image.new_from_buffer(bytes, "")
      "#{image.width} wide, corner #{image.getpoint(0, 0).map(&:to_i).join(",")}"
    end
  end

  test "a transparent scan reaches the engine on white, within the long edge" do
    transparent = Vips::Image.black(4000, 10, bands: 4).copy(interpretation: :srgb).write_to_buffer(".png")
    artifact = artifact_with([ transparent, "image/png" ])

    Artifact::Transcriber.new(ocr: DescribingOcr.new).transcribe(artifact)

    assert_equal "3000 wide, corner 255,255,255", artifact.reload.transcription.transcription_text
  end

  # What nearly every scan is. Flattening one failed in production, because
  # vips reads an opaque image's last colour band as its alpha.
  test "an ordinary opaque scan reaches the engine unchanged in colour" do
    grey = (Vips::Image.black(4000, 10) + 200).cast(:uchar)
    colour_jpeg = grey.bandjoin([ grey, grey ]).copy(interpretation: :srgb).write_to_buffer(".jpg")
    artifact = artifact_with([ colour_jpeg, "image/jpeg" ], [ grey.write_to_buffer(".jpg"), "image/jpeg" ])

    Artifact::Transcriber.new(ocr: DescribingOcr.new).transcribe(artifact)

    assert_equal "3000 wide, corner 200,200,200\n\n3000 wide, corner 200",
      artifact.reload.transcription.transcription_text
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

  # Another job or an admin writes the transcription while this one is at OCR.
  class OvertakenOcr
    def initialize(artifact) = @artifact = artifact

    def text_from(bytes)
      Transcription.create!(artifact: @artifact, transcription_text: "Written meanwhile")
      bytes
    end
  end

  def overtaken_transcriber(artifact)
    Artifact::Transcriber.new(ocr: OvertakenOcr.new(artifact)).tap do |transcriber|
      transcriber.define_singleton_method(:page_image) { |file| file.file.download }
    end
  end

  test "a transcription written during OCR is kept, not doubled" do
    artifact = artifact_with([ "Machine text", "image/jpeg" ])

    overtaken_transcriber(artifact).transcribe(artifact)

    assert_equal [ "Written meanwhile" ], Transcription.where(artifact: artifact).pluck(:transcription_text)
  end

  test "a replace overtaken during OCR updates the one row" do
    artifact = artifact_with([ "Machine text", "image/jpeg" ])

    overtaken_transcriber(artifact).transcribe(artifact, replace: true)

    assert_equal [ "Machine text" ], Transcription.where(artifact: artifact).pluck(:transcription_text)
  end

  test "an artifact cannot hold two transcriptions" do
    artifact = artifact_with([ "Machine text", "image/jpeg" ])
    Transcription.create!(artifact: artifact, transcription_text: "First")

    assert_raises(ActiveRecord::RecordNotUnique) do
      Transcription.create!(artifact: artifact, transcription_text: "Second")
    end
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
