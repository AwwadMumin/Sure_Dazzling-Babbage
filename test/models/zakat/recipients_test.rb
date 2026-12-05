require "test_helper"

class Zakat::RecipientsTest < ActiveSupport::TestCase
  test "loads the recipients from config/zakat_recipients.yml" do
    assert Zakat::Recipients.all.any?
    assert Zakat::Recipients.all.all? { |r| r.id.present? && r.name.present? }
  end

  test "ids are unique and a recipient is found by id" do
    ids = Zakat::Recipients.all.map(&:id)
    assert_equal ids.uniq, ids
    assert_equal ids.first, Zakat::Recipients.find(ids.first).id
    assert_nil Zakat::Recipients.find("nope")
  end

  test "duplicate ids are refused" do
    Zakat::Recipients.reset!
    YAML.stubs(:safe_load_file).returns("recipients" => [ { "id" => "a", "name" => "A" }, { "id" => "a", "name" => "B" } ])

    assert_raises(ArgumentError) { Zakat::Recipients.all }
  ensure
    YAML.unstub(:safe_load_file)
    Zakat::Recipients.reset!
  end
end
