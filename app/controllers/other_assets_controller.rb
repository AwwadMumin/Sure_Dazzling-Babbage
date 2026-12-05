class OtherAssetsController < ApplicationController
  include AccountableResource

  permitted_accountable_attributes(
    :id, :zakat_category, :zakat_quantity, :zakat_irrigation, :zakat_metal_use, :zakat_karat,
    :zakat_debtor_status, :zakat_debt_origin, :zakat_debt_deferred, :zakat_debt_since, :zakat_held_since, :zakat_harvested_on, :zakat_grazing_status
  )
end
