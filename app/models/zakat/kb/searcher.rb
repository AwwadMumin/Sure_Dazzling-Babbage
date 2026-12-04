# Nearest-chunk search over the indexed KB: embeds the query and orders vector_store_chunks by cosine distance.
class Zakat::Kb::Searcher
  include VectorStore::Embeddable

  # [[chunk_id, score], ...] best first.
  def search(query, limit)
    literal = "[#{embed(query).join(',')}]"
    rows = ActiveRecord::Base.connection.exec_query(
      <<~SQL,
        SELECT filename, 1 - (embedding <=> $1::vector) AS score
        FROM vector_store_chunks
        WHERE store_id = $2
        ORDER BY embedding <=> $1::vector
        LIMIT $3
      SQL
      "Zakat::Kb Search",
      [
        ActiveRecord::Relation::QueryAttribute.new("embedding", literal, ActiveRecord::Type::String.new),
        ActiveRecord::Relation::QueryAttribute.new("store_id", Zakat::Kb::STORE_ID, ActiveModel::Type::Value.new),
        ActiveRecord::Relation::QueryAttribute.new("limit", limit, ActiveModel::Type::Value.new)
      ]
    )
    rows.map { |r| [ r["filename"], r["score"].to_f ] }
  end
end
