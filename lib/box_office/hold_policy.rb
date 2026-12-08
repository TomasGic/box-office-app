# frozen_string_literal: true

module BoxOffice
  # Class that defines the hold rules in one place
  class HoldPolicy
    HOLD_DURATION = 10 * 60 # hold duration is 10 minutes, i.e 600 seconds
    MAX_SEATS_PER_HOLD = 6

    def self.expires_at(clock)
      raise ArgumentError, 'Clock must respond to #now' unless clock.respond_to?(:now)

      clock.now + HOLD_DURATION
    end

    def self.validate!(seat_count:)
      unless seat_count.is_a?(Integer) && seat_count >= 0
        raise ArgumentError, 'Seat count must be a non-negative integer'
      end

      return unless seat_count.zero? || seat_count > MAX_SEATS_PER_HOLD

      raise HoldLimitError, "Seat count cannot be zero or exceed #{MAX_SEATS_PER_HOLD}"
    end
  end
end
