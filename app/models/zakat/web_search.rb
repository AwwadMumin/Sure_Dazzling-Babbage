# Last resort when the rulebook has no answer: asks Gemini to answer with Google Search grounding
# and returns the text with the pages it used. The answer is never a ruling, only a lead the
# user must verify (the assistant is told so in Assistant::Function::SearchZakatWeb).
class Zakat::WebSearch
  Result = Data.define(:answer, :sources)
  Error = Class.new(StandardError)

  BASE = "https://generativelanguage.googleapis.com/v1beta/".freeze
  DEFAULT_MODEL = "gemini-2.5-flash".freeze

  def self.configured? = api_key.present?
  def self.api_key = ENV["GEMINI_API_KEY"].presence || VectorStore.embedding_access_token.presence
  def self.model = ENV["ZAKAT_WEB_MODEL"].presence || DEFAULT_MODEL

  def initialize(madhhab: nil)
    @madhhab = madhhab.presence
  end

  def call(question)
    raise Error, "not_configured" unless self.class.configured?

    response = connection.post("models/#{self.class.model}:generateContent") do |req|
      req.body = {
        contents: [ { role: "user", parts: [ { text: prompt(question) } ] } ],
        tools: [ { google_search: {} } ]
      }
    end
    raise Error, "Web search failed (HTTP #{response.status})" unless response.status == 200

    parse(response.body)
  rescue Faraday::Error => e
    raise Error, "Web search failed: #{e.class}"
  end

  private

    def prompt(question)
      school = @madhhab ? "the #{@madhhab} school" : "each of the four schools, kept separate"
      <<~PROMPT
        Find what reliable Islamic sources say about this Zakat question, for #{school}.
        Prefer official fatwa bodies (Dar al-Ifta Egypt, ZATCA, IslamWeb, Dorar al-Saniyya, IslamQA) over blogs.
        Say which source says what. If sources disagree or you find nothing solid, say so plainly.
        Do not invent numbers. Do not give a fatwa.

        Question: #{question}
      PROMPT
    end

    def parse(body)
      candidate = body.is_a?(Hash) ? Array(body["candidates"]).first : nil
      text = Array(candidate&.dig("content", "parts")).filter_map { |p| p["text"] }.join("\n").strip
      raise Error, "empty_answer" if text.blank?

      sources = Array(candidate.dig("groundingMetadata", "groundingChunks")).filter_map do |chunk|
        web = chunk["web"] or next
        { title: web["title"].to_s, url: web["uri"].to_s } if web["uri"].present?
      end.uniq { |s| s[:url] }

      Result.new(answer: text, sources: sources)
    end

    def connection
      Faraday.new(url: BASE) do |f|
        f.request :json
        f.response :json
        f.headers["x-goog-api-key"] = self.class.api_key
        f.options.timeout = 60
        f.options.open_timeout = 10
      end
    end
end
