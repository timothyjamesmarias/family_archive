# Failures show in /admin/jobs; there is no status column.
class TranscribeArtifactJob < ApplicationJob
  queue_as :default

  # Only what a later attempt can fix. A 4xx (bad key, oversized image) fails
  # the same way every time, and each attempt bills every page again.
  retry_on Faraday::ServerError, Faraday::ConnectionFailed, Faraday::TooManyRequestsError,
    wait: :polynomially_longer
  # The artifact was deleted before the job ran.
  discard_on ActiveJob::DeserializationError

  def perform(artifact, replace: false, writing: GoogleVision::HANDWRITTEN)
    Artifact::Transcriber.new(writing: writing).transcribe(artifact, replace: replace)
  end
end
