# frozen_string_literal: true

module BoxOffice
  # class that queries the database for events and maps the database rows from hashes into Event domain object
  class EventRepository
    def initialize(db)
      @db = db
    end

    def all_upcoming(clock)
      query = "#{base_query}WHERE e.starts_at > ? ORDER BY e.starts_at ASC"
      params = [clock.now.iso8601]
      rows = @db.execute(query, params)
      raise NotFoundError, 'No upcoming events found' if rows.empty?

      rows.map { |row| map_to_event(row) }
    end

    def find(id)
      query = "#{base_query}WHERE e.id = ?"
      params = [id]
      rows = @db.execute(query, params)
      raise NotFoundError, 'No events found' if rows.empty?

      matching_row = rows.first
      map_to_event(matching_row)
    end

    private

    def map_to_event(row)
      Event.new(
        id: row.fetch('id'),
        name: row.fetch('event_name'),
        starts_at: row.fetch('starts_at'),
        venue: row.fetch('venue_name')
      )
    end

    def base_query
      <<~SQL
        SELECT e.id, e.name AS event_name, e.starts_at, e.venue_id, v.name AS venue_name
        FROM events e JOIN venues v ON v.id = e.venue_id
      SQL
    end
  end
end
