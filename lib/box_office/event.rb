# frozen_string_literal: true

require 'time'

module BoxOffice
  # class representing the event domain object
  class Event
    attr_reader :id, :name, :starts_at, :venue_id

    def initialize(id:, name:, starts_at:, venue_id:)
      @id = id
      @name = name
      @starts_at = parse_time(starts_at)
      @venue_id = venue_id
    end

    private

    def parse_time(time)
      # converts the time value from the database into the isntance of Ruby's Time class
      Time.iso8601(time)
    end
  end
end
