# Money paid on early stays out of later calculations until the year it was
# paid for ends, but only while it is still held: once it is spent, what comes
# in afterwards is new money. Paying a completed year leaves nothing out.
module Zakat::Exclusions
  module_function

  # How much of the money paid early is still held, and so left out, on `date`.
  # `history` must reach back to the first of those payments.
  def held(cycles, history, date)
    early = cycles.select { |c| c.paid_on < c.ends_on && c.excluding?(date) }
    return 0.to_d if early.empty?

    (early.map(&:paid_on).min..date).reduce(0.to_d) do |held, day|
      held += early.select { |c| c.paid_on == day }.sum { |c| c.paid_net.to_d }
      history.recorded?(day) ? [ held, history.raw_net(day) ].min : held
    end
  end
end
