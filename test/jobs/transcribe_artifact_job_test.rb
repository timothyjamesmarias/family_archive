require "test_helper"

class TranscribeArtifactJobTest < ActiveJob::TestCase
  class FailingTranscriber
    def initialize(error) = @error = error
    def transcribe(*, **) = raise(@error)
  end

  # The job builds its own transcriber, so the class hands out a failing one.
  def with_transcriber_raising(error)
    failing = FailingTranscriber.new(error)
    Artifact::Transcriber.define_singleton_method(:new) { |*| failing }
    yield
  ensure
    Artifact::Transcriber.singleton_class.remove_method(:new)
  end

  def letter
    Artifact.create!(slug: SecureRandom.hex(4), artifact_type: "LETTER")
  end

  test "an outage is retried" do
    with_transcriber_raising(Faraday::ServerError.new("status 503")) do
      TranscribeArtifactJob.perform_now(letter)
    end

    assert_enqueued_jobs 1, only: TranscribeArtifactJob
  end

  test "a rejected request fails at once instead of billing the pages again" do
    with_transcriber_raising(Faraday::ForbiddenError.new("status 403")) do
      assert_raises(Faraday::ForbiddenError) { TranscribeArtifactJob.perform_now(letter) }
    end

    assert_no_enqueued_jobs only: TranscribeArtifactJob
  end
end
