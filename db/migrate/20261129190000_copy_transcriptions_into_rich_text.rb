# Transcriptions become Action Text so Lexxy can edit them. The plain column
# stays as the derived search and snippet text, so only the rich text rows
# are new.
class CopyTranscriptionsIntoRichText < ActiveRecord::Migration[8.1]
  class Row < ActiveRecord::Base
    self.table_name = "transcriptions"
  end

  def up
    now = Time.current
    rows = Row.pluck(:id, :transcription_text).map do |id, text|
      { name: "content", body: Transcription.html_from(text), record_type: "Transcription", record_id: id,
        created_at: now, updated_at: now }
    end
    ActionText::RichText.insert_all(rows) if rows.any?
  end

  def down
    execute "DELETE FROM action_text_rich_texts WHERE record_type = 'Transcription'"
  end
end
