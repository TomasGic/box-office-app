# frozen_string_literal: true

module BoxOffice
  # a small value object that keeps the ticket price amount in integer cents
  class Money
    attr_reader :cents, :currency

    def initialize(cents:, currency:)
      raise ArgumentError, 'Cents amount has to be an integer' unless cents.is_a?(Integer)

      @cents = cents
      @currency = currency
    end

    def +(other)
      check_currencies(other)
      new_cents = cents + other.cents
      self.class.new(cents: new_cents, currency: currency)
    end

    def -(other)
      check_currencies(other)
      new_cents = cents - other.cents
      self.class.new(cents: new_cents, currency: currency)
    end

    def *(other)
      raise TypeError, "cannot multiply money by #{other.class.name}" unless other.is_a?(Integer)

      new_cents = cents * other
      Money.new(cents: new_cents, currency: currency)
    end

    def coerce(other)
      raise TypeError, "#{other.class.name} can't be coerced into Money" unless other.is_a?(Integer)

      [self, other]
    end

    private

    def check_currencies(other)
      raise CurrencyMismatchError unless currency == other.currency
    end
  end
end
