# frozen_string_literal: true

module BoxOffice
  # A tiny object whose #now returns the current time in UTC
  class Clock
    def now
      Time.now.utc
    end
  end
end
