# frozen_string_literal: true

module BoxOffice
  class FakeClock
    def initialize(time)
      raise ArgumentError, 'time has to be an instance of the Time class' unless time.is_a?(Time)

      @time = time.utc
    end

    def now
      @time
    end

    def advance(seconds)
      raise ArgumentError unless seconds.is_a?(Numeric) && seconds.positive?

      @time = now + seconds
    end
  end
end
