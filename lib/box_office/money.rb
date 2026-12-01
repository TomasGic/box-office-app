# frozen_string_literal: true

module BoxOffice
  # a small value object that keeps the ticket price amount in integer cents
  class Money
    CURRENCY_SYMBOLS = {
      EUR: '€',
      USD: '$',
      GBP: '£'
    }.freeze

    include Comparable

    attr_reader :cents, :currency

    def initialize(cents:, currency: 'EUR')
      raise ArgumentError, 'Cents amount must be a non-negative integer' unless cents.is_a?(Integer) && cents >= 0
      raise ArgumentError, 'Currency cannot be empty or nil' if currency.nil? || currency.to_s.strip.empty?

      @cents = cents
      @currency = currency.to_s.strip.upcase.freeze
      freeze
    end

    def +(other)
      raise ArgumentError, "Cannot perform addition with #{other.class.name}" unless other.instance_of?(self.class)

      check_currencies_match(other, 'add', 'to')
      new_cents = cents + other.cents
      self.class.new(cents: new_cents, currency: currency)
    end

    def -(other)
      unless other.instance_of?(self.class)
        raise ArgumentError,
              "cannot subtract #{other.class.name} from #{self.class.name}"
      end

      check_currencies_match(other, 'subtract', 'from')
      new_cents = cents - other.cents
      self.class.new(cents: new_cents, currency: currency)
    end

    def *(other)
      raise ArgumentError, "Cannot multiply money by #{other.class.name}" unless other.is_a?(Integer)

      new_cents = cents * other
      self.class.new(cents: new_cents, currency: currency)
    end

    def coerce(other)
      raise TypeError, "#{other.class.name} can't be coerced into Money" unless other.is_a?(Integer)

      [self, other]
    end

    def percent_off(percent)
      unless percent.is_a?(Integer) && percent <= 100 && percent >= 1
        raise ArgumentError,
              'Percent should be an integer between 1 and 100 inclusive.'
      end

      # Ruby's Rational#round method rounds half away from zero, which is half up here because cents are never negative
      # For example 2000.5 cents becomes 2001.
      new_cents = (Rational(cents) * (1 - Rational(percent, 100))).round
      self.class.new(cents: new_cents, currency: currency)
    end

    def <=>(other)
      return nil unless other.instance_of?(self.class)

      check_currencies_match(other, 'compare', 'with')

      cents <=> other.cents
    end

    def zero?
      cents.zero?
    end

    def to_s
      currency_symbol = CURRENCY_SYMBOLS[currency.to_sym]
      whole, remainder = cents.abs.divmod(100)
      "#{currency_symbol}#{whole}.#{format('%02d', remainder)}"
    end

    def hash
      [self.class, cents, currency].hash
    end

    def eql?(other)
      return false unless other.instance_of?(self.class)

      cents == other.cents && currency == other.currency
    end

    private

    def check_currencies_match(other, verb, preposition)
      error_message = "Cannot #{verb} #{other.currency} #{preposition} #{currency}"
      raise CurrencyMismatchError, error_message unless currency == other.currency
    end
  end
end
