# The tabular (arithmetical) Islamic calendar, used to find where a lunar
# year ends. Real moon sightings can differ by a day.
module Zakat::Hijri
  EPOCH = 1_948_439

  module_function

  # Julian day number of a Hijri date.
  def to_jd(year, month, day)
    day + (29.5 * (month - 1)).ceil + (year - 1) * 354 + (3 + 11 * year).div(30) + EPOCH
  end

  # [year, month, day] of a date.
  def from_date(date)
    jd = date.jd
    year = (30 * (jd - to_jd(1, 1, 1)) + 10_646).div(10_631)
    year += 1 while to_jd(year + 1, 1, 1) <= jd
    year -= 1 while to_jd(year, 1, 1) > jd
    month = 1
    month += 1 while month < 12 && to_jd(year, month + 1, 1) <= jd
    [ year, month, jd - to_jd(year, month, 1) + 1 ]
  end

  def month_length(year, month)
    next_year, next_month = month == 12 ? [ year + 1, 1 ] : [ year, month + 1 ]
    to_jd(next_year, next_month, 1) - to_jd(year, month, 1)
  end

  # The same Hijri day one year on (the day the year is complete).
  def one_year_after(date)
    year, month, day = from_date(date)
    Date.jd(to_jd(year + 1, month, [ day, month_length(year + 1, month) ].min))
  end
end
