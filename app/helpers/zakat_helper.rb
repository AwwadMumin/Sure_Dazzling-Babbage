module ZakatHelper
  # [["bint_labun", 2], ["hiqqa", 1]] in words.
  def zakat_animals(animals)
    animals.map { |animal, count| t("zakat.animals.#{animal}", count: count) }.to_sentence
  end

  def zakat_kilos(kilos)
    number_with_precision(kilos, precision: 3, strip_insignificant_zeros: true, delimiter: ",")
  end

  # The tabular Hijri date; a sighting of the moon can differ by a day.
  def zakat_hijri_date(date)
    year, month, day = Zakat::Hijri.from_date(date)
    t("zakat.hijri_date", day: day, month: t("zakat.hijri_months.m#{month}"), year: year)
  end
end
