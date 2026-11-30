# Reads the text on a page image with Cloud Vision's DOCUMENT_TEXT_DETECTION.
# The only class that knows HTTP. The key travels in a header so it never
# shows up in a logged URL, and errors are raised without the request so it
# isn't inside them either.
class GoogleVision
  ENDPOINT = "https://vision.googleapis.com"

  class Error < StandardError; end

  def self.configured?
    ENV["GOOGLE_VISION_API_KEY"].present?
  end

  def initialize(api_key: ENV.fetch("GOOGLE_VISION_API_KEY"), adapter: [ Faraday.default_adapter ])
    @connection = Faraday.new(url: ENDPOINT, headers: { "X-Goog-Api-Key" => api_key }) do |faraday|
      faraday.request :json
      faraday.response :raise_error, include_request: false
      faraday.response :json
      faraday.adapter(*adapter)
    end
  end

  # A page with no text comes back as an empty response object; a failure on
  # the image itself comes back inside a 200.
  def text_from(bytes)
    result = @connection.post("v1/images:annotate", request_for(bytes)).body.fetch("responses").first
    raise Error, result.dig("error", "message") if result["error"]

    result.dig("fullTextAnnotation", "text").to_s
  end

  private

  def request_for(bytes)
    { requests: [ {
      image: { content: Base64.strict_encode64(bytes) },
      features: [ { type: "DOCUMENT_TEXT_DETECTION" } ]
    } ] }
  end
end
