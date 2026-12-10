module Admin
  class TranscriptionsController < BaseController
    def create
      return refuse("GOOGLE_VISION_API_KEY is not set.") unless GoogleVision.configured?
      return refuse("Only letters, documents and ledgers are transcribed.") unless artifact.type.written_record?

      TranscribeArtifactJob.perform_later(artifact, replace: true, writing: GoogleVision.writing(params[:writing]))
      notice = "Transcription started. It will appear here when it's ready."
      respond_to do |format|
        # Only the notice: the page reloads itself once, when the draft lands
        # (Transcription's refresh broadcast), not here as well.
        format.turbo_stream do
          flash.now[:notice] = notice
          render turbo_stream: turbo_stream.update("flash", partial: "layouts/flash")
        end
        format.html { redirect_to admin_artifact_path(artifact), notice: notice }
      end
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

    def refuse(reason)
      redirect_to admin_artifact_path(artifact), alert: reason
    end

    def artifact
      @artifact ||= Artifact.find(params[:artifact_id])
    end

    def transcription_params
      params.expect(transcription: [ :content ])
    end
  end
end
