require "test_helper"

class ArtifactTranscriptionsTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  teardown { ENV.delete("GOOGLE_VISION_API_KEY") }

  def upload(type)
    Artifact::Uploader.new.upload(files: [ fixture_file_upload("artifact.png", "image/png") ], artifact_type: type)
  end

  test "uploading a letter enqueues a transcription when the key is set" do
    ENV["GOOGLE_VISION_API_KEY"] = "test-key"

    artifact = upload("LETTER")

    assert_enqueued_with(job: TranscribeArtifactJob, args: [ artifact ])
  end

  test "uploading a photo enqueues no transcription" do
    ENV["GOOGLE_VISION_API_KEY"] = "test-key"

    assert_no_enqueued_jobs(only: TranscribeArtifactJob) { upload("PHOTO") }
  end

  test "without a key the upload hook stays quiet" do
    assert_no_enqueued_jobs(only: TranscribeArtifactJob) { upload("LETTER") }
  end

  test "the admin button enqueues a replacing transcription" do
    sign_in create_admin
    artifact = upload("LETTER")

    get admin_artifact_path(artifact)
    assert_select "form[action=?] button", admin_artifact_transcription_path(artifact), text: "Transcribe"

    post admin_artifact_transcription_path(artifact)

    assert_redirected_to admin_artifact_path(artifact)
    assert_enqueued_with(job: TranscribeArtifactJob, args: [ artifact, { replace: true } ])
  end

  test "the button asks before replacing an existing transcription" do
    sign_in create_admin
    artifact = upload("LETTER")
    artifact.create_transcription!(transcription_text: "Hand-written")

    get admin_artifact_path(artifact)

    assert_select "button[data-turbo-confirm]", text: "Transcribe"
  end

  test "photos have no transcribe button" do
    sign_in create_admin

    get admin_artifact_path(upload("PHOTO"))

    assert_select "button", text: "Transcribe", count: 0
  end

  test "non-admins cannot start a transcription" do
    sign_in User.create!(email: "m@example.com", password: "password123", name: "Member")
    artifact = upload("LETTER")

    post admin_artifact_transcription_path(artifact)

    assert_redirected_to root_path
    assert_no_enqueued_jobs(only: TranscribeArtifactJob)
  end
end
