# What is written under an assistant answer that used a Zakat tool: the rule
# excerpts it was given, the web pages it was given, and that this is no
# fatwa. Added by the app, so it does not depend on the model remembering to.
class Zakat::AssistantFooter
  DISCLAIMER = "Not a fatwa. Ask a qualified scholar.".freeze

  def self.for(tool_calls)
    zakat = tool_calls.select { |call| Assistant::ZAKAT_FUNCTION_CLASSES.map(&:name).include?(call.function_name) }
    return if zakat.empty?

    results = zakat.map { |call| [ call.function_name, call.function_result.as_json ] }.select { |_, r| r.is_a?(Hash) }
    chunks = results.flat_map { |_, r| Array(r["excerpts"]) }.map { |e| "#{e['id']} (#{e['section']})" }.uniq
    web = results.select { |_, r| r["source"] == "web" }.flat_map { |_, r| Array(r["sources"]) }.map { |s| s["url"] }.uniq

    lines = [ "Rule excerpts used: #{chunks.any? ? chunks.join('; ') : 'none'}" ]
    lines << "web: #{web.any? ? web.join(' ') : 'no sources returned'}" if results.any? { |_, r| r["source"] == "web" }
    lines << DISCLAIMER
    "\n\n---\n#{lines.join("  \n")}"
  end
end
