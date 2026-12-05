# The bodies a user can ask a Zakat question, read from config/zakat_scholars.yml.
module Zakat::Scholars
  Scholar = Data.define(:id, :name, :kind, :description, :url) do
    def contactable? = url.present?
  end

  PATH = Rails.root.join("config/zakat_scholars.yml").freeze

  class << self
    def all
      @all ||= load_all
    end

    def find(id) = all.find { |s| s.id == id.to_s }

    def reset!
      @all = nil
    end

    private

      def load_all
        entries = Array(YAML.safe_load_file(PATH)&.fetch("scholars", []))
        scholars = entries.map do |e|
          Scholar.new(id: e.fetch("id").to_s, name: e.fetch("name").to_s, kind: e["kind"].to_s.presence || "fatwa",
                      description: e["description"].to_s, url: e["url"].presence)
        end
        duplicates = scholars.map(&:id).tally.select { |_, n| n > 1 }.keys
        raise ArgumentError, "Duplicate Zakat scholar ids: #{duplicates.join(', ')}" if duplicates.any?

        scholars.freeze
      end
  end
end
