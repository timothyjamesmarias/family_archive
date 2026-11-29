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

  test "a page with no text reads as an empty string" do
    assert_equal "", vision_answering(responses: [ {} ]).text_from("page")
  end

  test "a per-image error inside a 200 raises" do
    vision = vision_answering(responses: [ { error: { code: 3, message: "Bad image data." } } ])

    error = assert_raises(GoogleVision::Error) { vision.text_from("page") }
    assert_equal "Bad image data.", error.message
  end

  test "an HTTP failure raises a Faraday error the job retries on" do
    stubs = Faraday::Adapter::Test::Stubs.new
    stubs.post("/v1/images:annotate") { [ 503, {}, "" ] }

    assert_raises(Faraday::Error) do
      GoogleVision.new(api_key: "test-key", adapter: [ :test, stubs ]).text_from("page")
    end
  end
end
