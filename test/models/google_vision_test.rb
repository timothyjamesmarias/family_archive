require "test_helper"

class GoogleVisionTest < ActiveSupport::TestCase
  def vision_answering(body)
    stubs = Faraday::Adapter::Test::Stubs.new
    stubs.post("/v1/images:annotate") do |env|
      assert_equal "test-key", env.request_headers["X-Goog-Api-Key"]
      assert_nil env.url.query
      assert_equal Base64.strict_encode64("page"), JSON.parse(env.body).dig("requests", 0, "image", "content")
      [ 200, { "Content-Type" => "application/json" }, body.to_json ]
    end
    GoogleVision.new(api_key: "test-key", adapter: [ :test, stubs ])
  end

  test "returns the page's full text" do
    vision = vision_answering(responses: [ { fullTextAnnotation: { text: "Dear Anna,\nAll is well." } } ])

    assert_equal "Dear Anna,\nAll is well.", vision.text_from("page")
  end

  # The request Vision would receive for a page read as the given writing.
  def request_sent(**options)
    sent = nil
    stubs = Faraday::Adapter::Test::Stubs.new
    stubs.post("/v1/images:annotate") do |env|
      sent = JSON.parse(env.body).dig("requests", 0)
      [ 200, { "Content-Type" => "application/json" }, { responses: [ {} ] }.to_json ]
    end
    GoogleVision.new(api_key: "test-key", adapter: [ :test, stubs ], **options).text_from("page")
    sent
  end

  test "pages are read as handwriting unless told otherwise" do
    assert_equal [ "en-t-i0-handwrit" ], request_sent.dig("imageContext", "languageHints")
    assert_equal [ "en-t-i0-handwrit" ],
      request_sent(writing: GoogleVision::HANDWRITTEN).dig("imageContext", "languageHints")
  end

  test "print is sent without a hint" do
    assert_not request_sent(writing: GoogleVision::PRINT).key?("imageContext")
  end

  test "a choice the form didn't offer falls back to handwritten" do
    assert_equal "print", GoogleVision.writing("print")
    assert_equal "handwritten", GoogleVision.writing("cuneiform")
    assert_equal "handwritten", GoogleVision.writing(nil)
  end

  test "a page with no text reads as an empty string" do
    assert_equal "", vision_answering(responses: [ {} ]).text_from("page")
  end

  test "a per-image error inside a 200 raises" do
    vision = vision_answering(responses: [ { error: { code: 3, message: "Bad image data." } } ])

    error = assert_raises(GoogleVision::Error) { vision.text_from("page") }
    assert_equal "Bad image data.", error.message
  end

  def vision_failing_with(status)
    stubs = Faraday::Adapter::Test::Stubs.new
    stubs.post("/v1/images:annotate") { [ status, {}, "" ] }
    GoogleVision.new(api_key: "test-key", adapter: [ :test, stubs ])
  end

  test "an outage raises a server error, a rejected request a client error" do
    assert_raises(Faraday::ServerError) { vision_failing_with(503).text_from("page") }
    assert_raises(Faraday::ClientError) { vision_failing_with(403).text_from("page") }
  end

  test "a raised error does not carry the key" do
    error = assert_raises(Faraday::Error) { vision_failing_with(403).text_from("page") }

    assert_not_includes error.inspect, "test-key"
  end
end
