# Writes a machine draft of an artifact's transcription: each image file, in
# sequence, read by the OCR engine, pages joined by a blank line. Never
# overwrites unless asked, since production has hand-written transcriptions.
class Artifact::Transcriber
  # Uploads can be 150 MB and a Vision request is capped near 10 MB; this long
  # edge keeps handwriting legible at well under that.
  LONG_EDGE = 3000
  JPEG_QUALITY = 85
  WHITE = [ 255, 255, 255 ].freeze

  def initialize(ocr: GoogleVision.new)
    @ocr = ocr
  end

  def transcribe(artifact, replace: false)
    return if artifact.transcription && !replace

    text = artifact.files.select(&:image?).map { |file| @ocr.text_from(page_image(file)) }
      .reject(&:blank?).join("\n\n")
    return if text.blank?

    write(artifact, text, replace: replace)
  end

  private

  # Looked up again because OCR takes long enough for another job or an
  # admin to have written one meanwhile; the unique index catches whoever
  # still gets in between the lookup and the insert. Updates in place:
  # create_transcription! over an existing row would destroy it, and its
  # translations with it.
  def write(artifact, text, replace:)
    existing = artifact.reload_transcription
    return if existing && !replace

    if existing
      existing.update!(transcription_text: text)
    else
      artifact.create_transcription!(transcription_text: text)
    end
  rescue ActiveRecord::RecordNotUnique
    retry
  end

  # In memory rather than a stored variant: the development IAM user can't
  # write to S3. Flattened onto white because JPEG has no alpha and vips
  # would otherwise turn a transparent background black, under dark ink.
  def page_image(file)
    file.file.open do |original|
      ImageProcessing::Vips.source(original).resize_to_limit(LONG_EDGE, LONG_EDGE)
        .flatten(background: WHITE)
        .call(save: false).write_to_buffer(".jpg", Q: JPEG_QUALITY)
    end
  end
end
