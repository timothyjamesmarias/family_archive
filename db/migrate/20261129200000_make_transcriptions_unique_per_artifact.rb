# Two transcription jobs finishing together must not leave an artifact with
# two rows; has_one would show either.
class MakeTranscriptionsUniquePerArtifact < ActiveRecord::Migration[8.1]
  def change
    remove_index :transcriptions, :artifact_id
    add_index :transcriptions, :artifact_id, unique: true
  end
end
