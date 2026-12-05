require "test_helper"

class Zakat::BoundariesTest < ActiveSupport::TestCase
  setup { @rules = Zakat::Rules.for("shafii") }

  test "camel thresholds" do
    sheep = ->(n) { [ [ "sheep", n ] ] }
    one = ->(animal, n = 1) { [ [ animal, n ] ] }
    assert_due "camels",
      4 => [], 5 => sheep.(1), 9 => sheep.(1), 10 => sheep.(2), 14 => sheep.(2), 15 => sheep.(3),
      19 => sheep.(3), 20 => sheep.(4), 24 => sheep.(4),
      25 => one.("bint_makhad"), 35 => one.("bint_makhad"),
      36 => one.("bint_labun"), 45 => one.("bint_labun"),
      46 => one.("hiqqa"), 60 => one.("hiqqa"),
      61 => one.("jadha"), 75 => one.("jadha"),
      76 => one.("bint_labun", 2), 90 => one.("bint_labun", 2),
      91 => one.("hiqqa", 2), 120 => one.("hiqqa", 2),
      121 => one.("bint_labun", 3)
  end

  test "cow thresholds" do
    assert_due "cows",
      29 => [], 30 => [ [ "tabi", 1 ] ], 39 => [ [ "tabi", 1 ] ],
      40 => [ [ "musinna", 1 ] ], 59 => [ [ "musinna", 1 ] ], 60 => [ [ "tabi", 2 ] ]
  end

  test "sheep thresholds" do
    { 39 => 0, 40 => 1, 120 => 1, 121 => 2, 200 => 2, 201 => 3, 399 => 3, 400 => 4, 499 => 4, 500 => 5 }.each do |count, due|
      assert_equal due, @rules.livestock_due("sheep", count).sum(&:last), "#{count} sheep"
    end
  end

  test "crops just below the threshold owe nothing" do
    assert_equal 0, @rules.crop_due_kg(BigDecimal("611.99"), "rain")
    assert_equal BigDecimal("61.2"), @rules.crop_due_kg(612, "rain")
  end

  private
    def assert_due(category, expected)
      expected.each { |count, due| assert_equal due, @rules.livestock_due(category, count), "#{count} #{category}" }
    end
end
