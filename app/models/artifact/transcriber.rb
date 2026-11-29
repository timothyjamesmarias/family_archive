# Writes a machine draft of an artifact's transcription: each image file, in
# sequence, read by the OCR engine, pages joined by a blank line. Never
# overwrites unless asked, since production has hand-written transcriptions.
class Artifact::Transcriber
  # Uploads can be 150 MB and a Vision request is capped near 10 MB; this long
  # edge keeps handwriting legible at well under that.
  LONG_EDGE = 3000
  JPEG_QUALITY = 85

  def initialize(ocr: GoogleVision.new)
    @ocr = ocr
  end

  def transcribe(artifact, replace: false)
    return if artifact.transcription && !replace

    text = artifact.files.select(&:image?).map { |file| @ocr.text_from(page_image(file)) }
      .reject(&:blank?).join("\n\n")
    return if text.blank?

    write(artifact, text)
  end

  private

  # Updates in place: create_transcription! on the has_one would destroy the
  # old row, and its translations with it.
  def write(artifact, text)
    if artifact.transcription
      artifact.transcription.update!(transcription_text: text)
    else
      artifact.create_transcription!(transcription_text: text)
    end
  end

  # In memory rather than a stored variant: the development IAM user can't
  # write to S3.
  def page_image(file)
    file.file.open do |original|
      ImageProcessing::Vips.source(original).resize_to_limit(LONG_EDGE, LONG_EDGE)
        .call(save: false).write_to_buffer(".jpg", Q: JPEG_QUALITY)
    end
  end
end
