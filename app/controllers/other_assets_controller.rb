class OtherAssetsController < ApplicationController
  include AccountableResource

  permitted_accountable_attributes(:id, :zakat_category, :zakat_quantity, :zakat_irrigation)
end
