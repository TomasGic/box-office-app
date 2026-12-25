# frozen_string_literal: true

require 'time'

module BoxOffice
  # class representing the event domain object
  class Event
    attr_reader :id, :name, :starts_at, :venue

    def initialize(id:, name:, starts_at:, venue:)
      @id = id
      @name = name

      # converts the time value from the database into the instance of Ruby's Time class
      @starts_at = Time.iso8601(starts_at)
      @venue = venue
    end
  end
end
