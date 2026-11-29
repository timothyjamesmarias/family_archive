module Admin
  # Drafts a transcription for every written artifact that has none. Only
  # enqueues, and without replace, so hand-written transcriptions are safe and
  # a second click is harmless.
  class TranscriptionBackfillsController < BaseController
    def show
      @written = Artifact.written.count
      @untranscribed = Artifact.untranscribed.count
      # Vision bills per image, not per artifact.
      @pages = ArtifactFile.where(artifact: Artifact.untranscribed).count
    end

    def create
      unless GoogleVision.configured?
        return redirect_to admin_transcription_backfill_path, alert: "GOOGLE_VISION_API_KEY is not set."
      end

      # ponytail: an artifact Vision finds no text in stays untranscribed and is
      # sent again by every backfill; record the attempt if that gets costly.
      jobs = Artifact.untranscribed.map { |artifact| TranscribeArtifactJob.new(artifact) }
      ActiveJob.perform_all_later(jobs)
      redirect_to admin_transcription_backfill_path,
        notice: "Enqueued #{helpers.pluralize(jobs.size, "transcription")}."
    end
  end
end
