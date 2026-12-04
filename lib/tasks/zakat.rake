namespace :zakat do
  desc "Embed the Zakat rules KB (db/data/zakat_rules_kb.json) into vector_store_chunks. Needs the EMBEDDING_* settings."
  task index_kb: :environment do
    count = Zakat::Kb::Indexer.call
    puts "Indexed #{count} Zakat KB chunks (#{Zakat::Kb.version})."
  rescue VectorStore::Error, Faraday::Error => e
    abort "Indexing failed: #{e.message}"
  end

  desc "Show what a query retrieves: bin/rails 'zakat:ask[hanafi,nisab of silver]'"
  task :ask, [ :madhhab, :query ] => :environment do |_, args|
    result = Zakat::Kb::Retriever.new(madhhab: args[:madhhab]).call(args[:query])
    puts "mode=#{result.mode} madhhab=#{result.madhhab.inspect}"
    result.excerpts.each { |e| puts "- #{e.id} [#{e.score.inspect}]#{' NEEDS_SCHOLAR' if e.needs_scholar} #{e.section}" }
  end
end
