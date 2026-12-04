require "test_helper"

class Zakat::WebSearchTest < ActiveSupport::TestCase
  Response = Struct.new(:status, :body)

  setup do
    ENV["GEMINI_API_KEY"] = "test-key"
    @search = Zakat::WebSearch.new(madhhab: "hanafi")
  end

  teardown { ENV.delete("GEMINI_API_KEY") }

  test "returns the answer and the pages it used" do
    body = { "candidates" => [ { "content" => { "parts" => [ { "text" => "Dar al-Ifta says X." } ] },
                                 "groundingMetadata" => { "groundingChunks" => [
                                   { "web" => { "uri" => "https://a.example/1", "title" => "A" } },
                                   { "web" => { "uri" => "https://a.example/1", "title" => "A again" } } ] } } ] }
    @search.stubs(:connection).returns(stub(post: Response.new(200, body)))

    result = @search.call("zakat on shares")

    assert_equal "Dar al-Ifta says X.", result.answer
    assert_equal [ { title: "A", url: "https://a.example/1" } ], result.sources
  end

  test "raises on an HTTP error or an empty answer" do
    @search.stubs(:connection).returns(stub(post: Response.new(403, {})))
    assert_raises(Zakat::WebSearch::Error) { @search.call("q") }

    @search.stubs(:connection).returns(stub(post: Response.new(200, { "candidates" => [] })))
    assert_raises(Zakat::WebSearch::Error) { @search.call("q") }
  end
end
