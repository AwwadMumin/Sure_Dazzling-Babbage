# For pages that only exist once Zakat is switched on in Settings > Preferences.
module ZakatEnabled
  extend ActiveSupport::Concern

  included do
    before_action :require_zakat_enabled!
  end

  private
    def require_zakat_enabled!
      redirect_to settings_preferences_path unless Current.user.zakat_enabled?
    end
end
