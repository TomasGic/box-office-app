# frozen_string_literal: true

module BoxOffice
  # Class that queries the database for seats for a specific event and can hold multiple seats at once
  class SeatRepository
    def initialize(db:, finder:)
      @db = db
      @finder = finder
    end

    def for_event(event_id)
      validate_event_id!(event_id)
      rows = @finder.find_seat_by_event_id(event_id)
      seats = rows.map { |row| @finder.map_to_event_seat(row) }
      raise NotFoundError, "No seats found for event id #{event_id}" if seats.empty?

      seats
    end

    def hold(event_id:, event_seat_ids:, token:, until_time:)
      validate_event_id!(event_id)
      validate_seat_ids!(event_seat_ids)
      validate_token!(token)
      validate_until_time!(until_time)
      event_seats = @finder.get_event_seats(event_id: event_id, event_seat_ids: event_seat_ids)
      raise NotFoundError, "Not every seat is in event #{event_id}" if event_seats.size != event_seat_ids.uniq.size

      ensure_all_available!(event_seats)

      @db.transaction do
        hold_seats(seats: event_seats, token: token, until_time: until_time)
      end
    end

    def release(ids:, token:)
      validate_seat_ids!(ids)
      validate_token!(token)
      held_seats = @finder.get_held_seats(event_seat_ids: ids, hold_token: token)
      return 0 if held_seats.empty?

      perform_release_transaction(held_seats)
    end

    def release_expired(clock)
      expired_seats = @finder.get_expired_seats(clock)
      return 0 if expired_seats.empty?

      perform_release_transaction(expired_seats)
    end

    private

    def validate_event_id!(event_id)
      raise ArgumentError, 'Event ID must be a positive integer' unless event_id.is_a?(Integer) && event_id.positive?
    end

    def validate_seat_ids!(seat_ids)
      raise ArgumentError, 'Seat IDs must be a non-empty array' if !seat_ids.is_a?(Array) || seat_ids.empty?
      raise ArgumentError, 'Seat IDs must be positive integers' unless seat_ids.all? do |id|
        id.is_a?(Integer) && id.positive?
      end
    end

    def validate_token!(token)
      raise ArgumentError, 'Hold token must be a non-empty string' if !token.is_a?(String) || token.strip.empty?
    end

    def validate_until_time!(time)
      raise ArgumentError, 'Until_time must be an instance of Time' unless time.is_a?(Time)
    end

    def hold_seats(seats:, token:, until_time:)
      seats.each do |seat|
        seat.hold(token: token, until_time: until_time)
        persist_hold(seat)
      end
    end

    def perform_release_transaction(seats)
      @db.transaction do
        released_seats = []
        seats.each do |seat|
          seat.release
          released_seats << seat if persist_release(seat) == 1
        end
        raise SeatReleaseError, 'Some seats could not be released' if released_seats.size != seats.size

        released_seats.size
      end
    end

    def ensure_all_available!(event_seats)
      unavailable_seats = event_seats.reject(&:available?)
      return if unavailable_seats.empty?

      seat_labels = unavailable_seats.map(&:label).join(', ')
      raise SeatUnavailableError, "The following seats are not available: #{seat_labels}"
    end

    def persist_hold(event_seat)
      query = <<~SQL
        UPDATE event_seats SET status = 'held', hold_token = ?, held_until = ?
        WHERE id = ? AND status = 'available'
      SQL

      params = [event_seat.token, event_seat.until_time.iso8601, event_seat.id]
      @db.execute(query, params)
      raise SeatUnavailableError, "Seat #{event_seat.label} is no longer available" unless @db.changes == 1
    end

    def persist_release(event_seat)
      query = <<~SQL
        UPDATE event_seats SET status = 'available', hold_token = NULL, held_until = NULL
        WHERE id = ? AND status = 'held'
      SQL
      @db.execute(query, [event_seat.id])
      @db.changes
    end
  end
end
