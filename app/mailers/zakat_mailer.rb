class ZakatMailer < ApplicationMailer
  # `events` are { title:, date: }, soonest first. Amounts are left out of the email.
  def reminder(user:, events:)
    @events = events
    @family = user.family
    @zakat_url = zakat_url

    I18n.with_locale(@family.locale.presence || I18n.default_locale) do
      first = events.first
      mail(to: user.email, subject: t(".subject", title: first[:title], date: I18n.l(first[:date], format: :long)))
    end
  end
end
