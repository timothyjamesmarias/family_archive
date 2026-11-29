# Failures show in /admin/jobs; there is no status column.
class TranscribeArtifactJob < ApplicationJob
  queue_as :default

  retry_on Faraday::Error, wait: :polynomially_longer
  # The artifact was deleted before the job ran.
  discard_on ActiveJob::DeserializationError

  def perform(artifact, replace: false)
    Artifact::Transcriber.new.transcribe(artifact, replace: replace)
  end
end
