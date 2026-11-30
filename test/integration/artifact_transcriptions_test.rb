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
    ENV["GOOGLE_VISION_API_KEY"] = "test-key"

    get admin_artifact_path(artifact)
    assert_select "form[action=?] button", admin_artifact_transcription_path(artifact), text: "Transcribe"
    assert_select "button[data-turbo-confirm]", text: "Transcribe", count: 0
    assert_select "form[action=?] select[name=writing] option", admin_artifact_transcription_path(artifact), count: 2

    post admin_artifact_transcription_path(artifact)

    assert_redirected_to admin_artifact_path(artifact)
    assert_enqueued_with(job: TranscribeArtifactJob, args: [ artifact, { replace: true, writing: "handwritten" } ])
  end

  test "the button can send a typed letter as print" do
    sign_in create_admin
    artifact = upload("LETTER")
    ENV["GOOGLE_VISION_API_KEY"] = "test-key"

    post admin_artifact_transcription_path(artifact), params: { writing: "print" }

    assert_enqueued_with(job: TranscribeArtifactJob, args: [ artifact, { replace: true, writing: "print" } ])
  end

  test "without a key the button says so and enqueues nothing" do
    sign_in create_admin
    artifact = upload("LETTER")

    post admin_artifact_transcription_path(artifact)

    assert_equal "GOOGLE_VISION_API_KEY is not set.", flash[:alert]
    assert_no_enqueued_jobs(only: TranscribeArtifactJob)
  end

  test "a photo is not sent for transcription" do
    sign_in create_admin
    artifact = upload("PHOTO")
    ENV["GOOGLE_VISION_API_KEY"] = "test-key"

    post admin_artifact_transcription_path(artifact)

    assert_match "Only letters", flash[:alert]
    assert_no_enqueued_jobs(only: TranscribeArtifactJob)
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

  test "the artifact page shows the transcription in an editable field" do
    sign_in create_admin
    artifact = upload("LETTER")
    artifact.create_transcription!(transcription_text: "Dear Anna")

    get admin_artifact_path(artifact)

    assert_select "form[action=?] lexxy-editor[attachments=false]", admin_artifact_transcription_path(artifact)
    assert_select "lexxy-editor[value*=?]", "Dear Anna"
  end

  test "saving edits the transcription in place and keeps its translations" do
    sign_in create_admin
    artifact = upload("LETTER")
    transcription = artifact.create_transcription!(transcription_text: "Dear Ana")
    transcription.translations.create!(translated_text: "Milá Anna", target_language: "sk")

    patch admin_artifact_transcription_path(artifact),
      params: { transcription: { content: "<p>Dear <strong>Anna</strong>,</p><p>Write soon.</p>" } }

    assert_redirected_to admin_artifact_path(artifact)
    assert_includes transcription.reload.content.to_s, "<strong>Anna</strong>"
    assert_equal "Dear Anna,\n\nWrite soon.", transcription.transcription_text
    assert_equal 1, transcription.translations.count
  end

  test "saving writes a first transcription by hand" do
    sign_in create_admin
    artifact = upload("LETTER")

    patch admin_artifact_transcription_path(artifact), params: { transcription: { content: "<p>Dear Anna</p>" } }

    assert_equal "Dear Anna", artifact.reload.transcription.transcription_text
  end

  test "a blank save is refused and leaves the transcription alone" do
    sign_in create_admin
    artifact = upload("LETTER")
    artifact.create_transcription!(transcription_text: "Dear Anna")

    patch admin_artifact_transcription_path(artifact), params: { transcription: { content: "<p><br></p>" } }

    assert_match "can't be blank", flash[:alert]
    assert_equal "Dear Anna", artifact.reload.transcription.transcription_text
  end

  test "removing deletes the transcription" do
    sign_in create_admin
    artifact = upload("LETTER")
    artifact.create_transcription!(transcription_text: "Garbled draft")

    delete admin_artifact_transcription_path(artifact)

    assert_redirected_to admin_artifact_path(artifact)
    assert_nil artifact.reload.transcription
  end

  test "non-admins cannot edit a transcription" do
    sign_in User.create!(email: "m@example.com", password: "password123", name: "Member")
    artifact = upload("LETTER")

    patch admin_artifact_transcription_path(artifact), params: { transcription: { content: "<p>Vandalism</p>" } }

    assert_redirected_to root_path
    assert_nil artifact.reload.transcription
  end

  test "non-admins cannot start a transcription" do
    sign_in User.create!(email: "m@example.com", password: "password123", name: "Member")
    artifact = upload("LETTER")

    post admin_artifact_transcription_path(artifact)

    assert_redirected_to root_path
    assert_no_enqueued_jobs(only: TranscribeArtifactJob)
  end
end
