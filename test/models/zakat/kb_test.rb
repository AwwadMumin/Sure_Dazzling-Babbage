require "test_helper"

class Zakat::KbTest < ActiveSupport::TestCase
  test "loads every chunk with its metadata" do
    assert_equal 106, Zakat::Kb.chunks.size
    assert_equal Zakat::Kb.chunks.size, Zakat::Kb.chunks.map(&:id).uniq.size
    assert Zakat::Kb.chunks.all? { |c| c.doc_type == "rule" && c.text.present? }
    assert_equal 2, Zakat::Kb.chunks.count(&:always_include?)
  end

  test "a chunk naming other schools is hidden from a user of one school" do
    chunk = Zakat::Kb.chunks.find { |c| c.madhhabs == [ "hanafi" ] } || Zakat::Kb.chunks.find { |c| c.madhhabs.size == 1 }
    other = (Zakat::MADHHABS - chunk.madhhabs).first

    assert chunk.for_madhhab?(chunk.madhhabs.first)
    assert_not chunk.for_madhhab?(other)
    assert chunk.for_madhhab?(nil)
  end
end
