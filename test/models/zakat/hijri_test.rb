require "test_helper"

class Zakat::HijriTest < ActiveSupport::TestCase
  test "converts a date to the Hijri calendar and back" do
    assert_equal [ 1, 1, 1 ], Zakat::Hijri.from_date(Date.jd(Zakat::Hijri.to_jd(1, 1, 1)))
    [ Date.new(2024, 3, 11), Date.new(2026, 12, 4), Date.new(2027, 1, 1) ].each do |date|
      year, month, day = Zakat::Hijri.from_date(date)
      assert_equal date, Date.jd(Zakat::Hijri.to_jd(year, month, day))
    end
  end

  test "a lunar year is 354 or 355 days" do
    (0..40).each do |offset|
      start = Date.new(2026, 1, 1) + offset * 9
      days = (Zakat::Hijri.one_year_after(start) - start).to_i
      assert_includes [ 354, 355 ], days, start.to_s
    end
  end
end
