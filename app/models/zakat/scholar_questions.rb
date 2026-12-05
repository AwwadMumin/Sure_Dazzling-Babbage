# A user's questions to a scholar and the answers they wrote down, kept in the user's preferences
# under "zakat_scholar_questions" (no table of its own).
#
# An answer is a note for the user. It never changes a Zakat figure: nothing in Zakat::Calculator reads it.
class Zakat::ScholarQuestions
  KEY = "zakat_scholar_questions".freeze
  LIMIT = 100
  MAX_TEXT = 4000

  Question = Data.define(:id, :scholar_id, :madhhab, :body, :asked_on, :answer, :answered_by, :answered_on) do
    def answered? = answer.present?
    def scholar = Zakat::Scholars.find(scholar_id)
  end

  def initialize(user)
    @user = user
  end

  # Newest first.
  def all
    raw.map { |h| build(h) }.sort_by { |q| [ q.asked_on.to_s, q.id ] }.reverse
  end

  def find(id) = all.find { |q| q.id == id.to_s }

  # Returns the new question, or nil when the scholar is unknown or the text is empty.
  def ask(scholar_id:, body:)
    body = body.to_s.strip.first(MAX_TEXT)
    return nil if body.blank? || Zakat::Scholars.find(scholar_id).nil?

    entry = { "id" => SecureRandom.uuid, "scholar_id" => scholar_id.to_s, "madhhab" => @user.zakat_madhhab,
              "body" => body, "asked_on" => Date.current.iso8601 }
    write { |list| (list << entry).last(LIMIT) }
    build(entry)
  end

  # Writes down the scholar's answer. Returns false when the question is not found or the answer is empty.
  def answer(id, answer:, answered_by: nil)
    answer = answer.to_s.strip.first(MAX_TEXT)
    return false if answer.blank?

    found = false
    write do |list|
      list.map do |h|
        next h unless h["id"] == id.to_s

        found = true
        h.merge("answer" => answer, "answered_by" => answered_by.to_s.strip.first(200).presence,
                "answered_on" => Date.current.iso8601)
      end
    end
    found
  end

  def remove(id)
    write { |list| list.reject { |h| h["id"] == id.to_s } }
  end

  private

    def raw
      Array(@user.preferences&.dig(KEY)).select { |h| h.is_a?(Hash) && h["id"].present? }
    end

    # with_locked_preferences is private on User; it re-reads the row under a lock so other keys are kept.
    def write
      @user.send(:with_locked_preferences) do |prefs|
        list = Array(prefs[KEY]).select { |h| h.is_a?(Hash) }
        prefs[KEY] = yield(list)
      end
    end

    def build(h)
      Question.new(id: h["id"], scholar_id: h["scholar_id"], madhhab: h["madhhab"], body: h["body"].to_s,
                   asked_on: h["asked_on"], answer: h["answer"], answered_by: h["answered_by"], answered_on: h["answered_on"])
    end
end
