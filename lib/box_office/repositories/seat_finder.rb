# frozen_string_literal: true

require 'time'

module BoxOffice
  # class that queries database for event seats and maps database rows to event seat objects
  class SeatFinder
    def initialize(db)
      @db = db
    end

    def find_seat_by_event_id(event_id)
      query = "#{base_query}WHERE es.event_id = ?"
      @db.execute(query, [event_id])
    end

    def get_event_seats(event_id:, event_seat_ids:)
      placeholders = create_placeholders(event_seat_ids)
      query = "#{base_query}WHERE es.event_id = ? AND es.id IN (#{placeholders})"
      rows = @db.execute(query, [event_id, *event_seat_ids])
      rows.map { |row| map_to_event_seat(row) }
    end

    def get_held_seats(event_seat_ids:, hold_token:)
      placeholders = create_placeholders(event_seat_ids)
      query = "#{base_query}WHERE es.id IN (#{placeholders}) AND es.status = 'held' AND es.hold_token = ?"
      rows = @db.execute(query, [*event_seat_ids, hold_token])
      rows.map { |row| map_to_event_seat(row) }
    end

    def get_expired_seats(clock)
      query = "#{base_query}WHERE es.status = 'held'"
      rows = @db.execute(query)
      seats = rows.map { |row| map_to_event_seat(row) }
      seats.filter { |seat| seat.expired?(clock) }
    end

    def map_to_event_seat(row)
      until_time_raw = row.fetch('held_until')
      until_time = until_time_raw ? Time.iso8601(until_time_raw) : nil

      EventSeat.new(
        id: row.fetch('id'),
        label: "#{row.fetch('section_name')} #{row.fetch('row_label')}-#{row.fetch('seat_number')}",
        state: row.fetch('status'),
        price: Money.new(cents: row.fetch('price_cents')),
        token: row.fetch('hold_token'),
        until_time: until_time
      )
    end

    private

    def base_query
      <<~SQL
        SELECT es.id, es.status, es.hold_token, es.held_until, seats.row_label,
               seats.seat_number, sec.name AS section_name, sec.price_cents
        FROM event_seats es
        JOIN seats ON seats.id = es.seat_id
        JOIN sections sec ON sec.id = seats.section_id
      SQL
    end

    def create_placeholders(from_values)
      Array.new(from_values.length, '?').join(', ')
    end
  end
end
