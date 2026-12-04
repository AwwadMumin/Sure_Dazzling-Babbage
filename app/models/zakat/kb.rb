# The Zakat rules knowledge base: 106 pre-chunked rule excerpts from
# docs/zakat/ZAKAT_INDIVIDUAL_RULES_EN_v5.md, loaded from db/data/zakat_rules_kb.json.
#
# The file's own retrieval_policy is enforced in Zakat::Kb::Retriever:
#   - numbers and formulas come only from `rule` chunks,
#   - always_include chunks are always sent first,
#   - a chunk with an open question means "ask a scholar", never one firm number,
#   - one madhhab per answer (no talfiq).
module Zakat::Kb
  STORE_ID = "zakat-kb".freeze
  PATH = Rails.root.join("db/data/zakat_rules_kb.json").freeze

  Chunk = Data.define(:id, :section_id, :section_title, :text, :madhhabs, :confidence_tags,
                      :open_question, :always_include, :doc_type) do
    def open_question? = open_question
    def always_include? = always_include

    # True when this excerpt may be shown for a user following `madhhab`.
    # A chunk that names no school is general; one that names schools must name theirs.
    def for_madhhab?(madhhab)
      madhhab.blank? || madhhabs.empty? || madhhabs.include?(madhhab.to_s)
    end

    # What gets embedded: the heading helps short queries find the right chunk.
    def embedding_text = "#{section_title}\n#{text}"
  end

  class << self
    def version = data.dig("meta", "version")

    def chunks
      @chunks ||= data.fetch("chunks").map { |c| build_chunk(c) }.freeze
    end

    def find(chunk_id) = index[chunk_id]

    # Cleared by tests that swap the file.
    def reset!
      @data = @chunks = @index = nil
    end

    private

      def data
        @data ||= JSON.parse(File.read(PATH))
      end

      def index
        @index ||= chunks.index_by(&:id)
      end

      def build_chunk(c)
        Chunk.new(
          id: c.fetch("chunk_id"),
          section_id: c["section_id"].to_s,
          section_title: c["section_title"].to_s,
          text: c.fetch("text"),
          madhhabs: Array(c["madhhabs_mentioned"]).map(&:to_s).freeze,
          confidence_tags: Array(c["confidence_tags"]).map(&:to_s).freeze,
          open_question: c["has_open_question"] ? true : false,
          always_include: c["always_include"] ? true : false,
          doc_type: c["doc_type"].to_s
        )
      end
  end
end
