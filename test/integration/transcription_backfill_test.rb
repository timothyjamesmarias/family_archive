require "test_helper"

class TranscriptionBackfillTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  teardown { ENV.delete("GOOGLE_VISION_API_KEY") }

  def upload(type)
    Artifact::Uploader.new.upload(files: [ fixture_file_upload("artifact.png", "image/png") ], artifact_type: type)
  end

  test "the backfill drafts only written artifacts that have no transcription" do
    sign_in create_admin
    letter = upload("LETTER")
    upload("LEDGER").create_transcription!(transcription_text: "Hand-written")
    upload("PHOTO")
    ENV["GOOGLE_VISION_API_KEY"] = "test-key"

    post admin_transcription_backfill_path

    assert_redirected_to admin_transcription_backfill_path
    assert_enqueued_jobs 1, only: TranscribeArtifactJob
    assert_enqueued_with(job: TranscribeArtifactJob, args: [ letter, { writing: "handwritten" } ])
  end

  test "a backfill can read its batch as print" do
    sign_in create_admin
    letter = upload("LETTER")
    ENV["GOOGLE_VISION_API_KEY"] = "test-key"

    post admin_transcription_backfill_path, params: { writing: "print" }

    assert_enqueued_with(job: TranscribeArtifactJob, args: [ letter, { writing: "print" } ])
  end

  test "the page counts what a backfill would send" do
    sign_in create_admin
    upload("LETTER")
    upload("DOCUMENT").create_transcription!(transcription_text: "Hand-written")
    Artifact.untranscribed.first.files.create!(file_sequence: 2).file.attach(
      io: StringIO.new("%PDF"), filename: "scan.pdf", content_type: "application/pdf", identify: false
    )

    get admin_transcription_backfill_path

    assert_select "dd", text: "2"
    assert_select "dd", text: "1", count: 2
    assert_select "form[action=?] button", admin_transcription_backfill_path, text: "Backfill"
    assert_select "form[action=?] select[name=writing]", admin_transcription_backfill_path
  end

  test "without a key nothing is enqueued" do
    sign_in create_admin
    upload("LETTER")

    post admin_transcription_backfill_path

    assert_redirected_to admin_transcription_backfill_path
    assert_equal "GOOGLE_VISION_API_KEY is not set.", flash[:alert]
    assert_no_enqueued_jobs(only: TranscribeArtifactJob)
  end

  test "non-admins cannot run a backfill" do
    sign_in User.create!(email: "m@example.com", password: "password123", name: "Member")
    upload("LETTER")
    ENV["GOOGLE_VISION_API_KEY"] = "test-key"

    post admin_transcription_backfill_path

    assert_redirected_to root_path
    assert_no_enqueued_jobs(only: TranscribeArtifactJob)
  end
end
