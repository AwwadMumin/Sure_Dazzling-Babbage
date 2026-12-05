# How many animals one herd entry held from a date on, and whether they grazed.
# Written by OtherAsset whenever the count or the grazing changes, so that a
# herd's year is judged by what it held during that year.
class ZakatHeadCount < ApplicationRecord
  validates :category, inclusion: { in: Zakat::LIVESTOCK_CATEGORIES }
  validates :counted_on, presence: true
  validates :count, numericality: { greater_than_or_equal_to: 0 }

  def self.record(user_id:, other_asset_id:, category:, grazing_status:, counted_on:, count:)
    upsert({ user_id: user_id, other_asset_id: other_asset_id, category: category, grazing_status: grazing_status,
             counted_on: counted_on, count: count }, unique_by: %i[other_asset_id counted_on])
  end
end
