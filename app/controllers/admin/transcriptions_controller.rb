module Admin
  class TranscriptionsController < BaseController
    def create
      artifact = Artifact.find(params[:artifact_id])
      TranscribeArtifactJob.perform_later(artifact, replace: true)
      redirect_to admin_artifact_path(artifact), notice: "Transcription started. Reload in a minute to see it."
    end
  end
end
