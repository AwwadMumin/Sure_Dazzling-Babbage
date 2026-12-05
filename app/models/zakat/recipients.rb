# The organisations a user can pay Zakat to, read from config/zakat_recipients.yml.
module Zakat::Recipients
  Recipient = Data.define(:id, :name, :kind, :description, :website, :sample) do
    def sample? = sample
  end

  PATH = Rails.root.join("config/zakat_recipients.yml").freeze

  class << self
    def all
      @all ||= load_all
    end

    def find(id) = all.find { |r| r.id == id.to_s }

    # Cleared by tests that swap the file.
    def reset!
      @all = nil
    end

    private

      def load_all
        entries = Array(YAML.safe_load_file(PATH)&.fetch("recipients", []))
        recipients = entries.map do |e|
          Recipient.new(
            id: e.fetch("id").to_s, name: e.fetch("name").to_s, kind: e["kind"].to_s.presence || "other",
            description: e["description"].to_s, website: e["website"].presence, sample: e["sample"] ? true : false
          )
        end
        duplicates = recipients.map(&:id).tally.select { |_, n| n > 1 }.keys
        raise ArgumentError, "Duplicate Zakat recipient ids: #{duplicates.join(', ')}" if duplicates.any?

        recipients.freeze
      end
  end
end
