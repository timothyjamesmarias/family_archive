module Admin
  module Artifacts
    # The artifact page's transcription editor: the text the public reader
    # shows, hand-written or a machine draft, saved or removed in place.
    class TranscriptionComponent < ApplicationComponent
      def initialize(artifact:)
        @artifact = artifact
      end

      private

      attr_reader :artifact

      def transcription
        artifact.transcription
      end

      def editable
        transcription || Transcription.new
      end

      def remove_confirmation
        return "Remove this transcription?" if transcription.translations.none?

        "Remove this transcription and its #{helpers.pluralize(transcription.translations.size, "translation")}?"
      end
    end
  end
end
