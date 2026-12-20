# frozen_string_literal: true

require_relative '../event'

module BoxOffice
  # class that queries the database for events and maps the database rows from hashes into Event domain object
  class EventRepository
    def initialize(db)
      @db = db
    end

    def all_upcoming(clock)
      query = 'SELECT * FROM events WHERE starts_at > ? ORDER BY starts_at ASC'
      params = [clock.now.iso8601]
      rows = @db.execute(query, params)
      raise BoxOffice::FoundError, 'No upcoming events found' if rows.empty?

      rows.map { |row| map_to_event(row) }
    end

    def find_by_id(id)
      query = 'SELECT id, name, starts_at, venue_id FROM events WHERE id = ?'
      params = [id]
      rows = @db.execute(query, params)
      raise BoxOffice::NotFoundError, 'No events found' if rows.empty?

      matching_row = rows.first
      map_to_event(matching_row)
    end

    private

    def map_to_event(row)
      Event.new(
        id: row.fetch('id'),
        name: row.fetch('name'),
        starts_at: row.fetch('starts_at'),
        venue_id: row.fetch('venue_id')
      )
    end
  end
end
