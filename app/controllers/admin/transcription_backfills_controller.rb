module Admin
  # Drafts a transcription for every written artifact that has none. Only
  # enqueues, and without replace, so hand-written transcriptions are safe. A
  # second click while the first batch runs reads the same pages again and
  # writes nothing new.
  class TranscriptionBackfillsController < BaseController
    def show
      @written = Artifact.written.count
      @untranscribed = Artifact.untranscribed.count
      # Vision bills per image, not per artifact, and never sees other files.
      @pages = ArtifactFile.where(artifact: Artifact.untranscribed).joins(:file_blob)
        .where("active_storage_blobs.content_type LIKE 'image/%'").count
    end

    def create
      unless GoogleVision.configured?
        return redirect_to admin_transcription_backfill_path, alert: "GOOGLE_VISION_API_KEY is not set."
      end

      # ponytail: an artifact Vision finds no text in stays untranscribed and is
      # sent again by every backfill; record the attempt if that gets costly.
      writing = GoogleVision.writing(params[:writing])
      jobs = Artifact.untranscribed.map { |artifact| TranscribeArtifactJob.new(artifact, writing: writing) }
      ActiveJob.perform_all_later(jobs)
      redirect_to admin_transcription_backfill_path,
        notice: "Enqueued #{helpers.pluralize(jobs.size, "transcription")}."
    end
  end
end
