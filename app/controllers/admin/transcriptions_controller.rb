module Admin
  class TranscriptionsController < BaseController
    def create
      TranscribeArtifactJob.perform_later(artifact, replace: true)
      redirect_to admin_artifact_path(artifact), notice: "Transcription started. Reload in a minute to see it."
    end

    # Saves onto the existing row: replacing it would take its translations.
    def update
      transcription = artifact.transcription || artifact.build_transcription
      if transcription.update(transcription_params)
        redirect_to admin_artifact_path(artifact), notice: "Transcription saved."
      else
        redirect_to admin_artifact_path(artifact), alert: "A transcription can't be blank. Use Remove to delete it."
      end
    end

    def destroy
      artifact.transcription&.destroy!
      redirect_to admin_artifact_path(artifact), notice: "Transcription removed."
    end

    private

    def artifact
      @artifact ||= Artifact.find(params[:artifact_id])
    end

    def transcription_params
      params.expect(transcription: [ :content ])
    end
  end
end
