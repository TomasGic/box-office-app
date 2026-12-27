# frozen_string_literal: true

module BoxOffice
  class Error < StandardError; end
  class CurrencyMismatchError < Error; end
  class InvalidTransitionError < Error; end
  class HoldLimitError < Error; end
  class NotFoundError < Error; end
  class SeatUnavailableError < Error; end
  class SeatReleaseError < Error; end
end
