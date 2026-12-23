# frozen_string_literal: true

module BoxOffice
  # This class defines rules for transitioning between states: available, held and sold, and refuses the rest loudly.
  class EventSeat
    VALID_TRANSITIONS = {
      'available' => ['held'],
      'held' => %w[sold available],
      'sold' => []
    }.freeze
    attr_reader :id, :label, :state, :price, :token, :until_time

    def initialize(id:, label:, state:, price: nil, token: nil, until_time: nil)
      @id = id
      @label = normalize_label(label)
      @state = normalize_state(state)
      @token = normalize_token(token)
      @until_time = until_time
      @price = price
      validate!
    end

    def hold(token:, until_time:)
      unless valid_transition?(current_state: state, new_state: 'held')
        raise InvalidTransitionError, "Seat #{label} cannot go from #{state} to held"
      end

      new_token = normalize_token(token)

      raise ArgumentError, 'Held seat needs a valid token.' if new_token.nil? || new_token.to_s.strip.empty?
      raise ArgumentError, 'Until_time has to be an instance of Time' unless until_time.is_a?(Time)

      @state = 'held'
      @token = new_token
      @until_time = until_time
    end

    def held?
      state == 'held'
    end

    def sell(token:)
      raise ArgumentError, 'Token cannot be nil or empty' if token.nil? || token.to_s.strip.empty?
      unless valid_transition?(current_state: state, new_state: 'sold')
        raise InvalidTransitionError, "Seat #{label} cannot go from #{state} to sold"
      end
      unless self.token == normalize_token(token)
        raise InvalidTransitionError, "Seat #{label} is held by another visitor"
      end

      @state = 'sold'
      @token = nil
      @until_time = nil
    end

    def sold?
      state == 'sold'
    end

    def release
      unless valid_transition?(current_state: state, new_state: 'available')
        raise InvalidTransitionError, "Seat #{label} cannot go from #{state} to available"
      end

      @state = 'available'
      @token = nil
      @until_time = nil
    end

    def available?
      state == 'available'
    end

    def expired?(clock)
      raise ArgumentError, 'Clock must respond to #now' unless clock.respond_to?(:now)
      return false unless held?

      # Expired from held_until on (>=): held_until is the first second the seat is free again,
      # not the last second it's held, so a hold lasts exactly HOLD_DURATION and 10:00 is already expired.
      clock.now >= @until_time
    end

    private

    def valid_transition?(current_state:, new_state:)
      VALID_TRANSITIONS.fetch(current_state, []).include?(new_state)
    end

    def validate!
      validate_id!
      validate_state!
      validate_label!
      validate_token!
      validate_until_time!
      validate_price!
    end

    def validate_id!
      raise ArgumentError, 'ID cannot be nil.' if id.nil?
      raise ArgumentError, 'ID has to be a positive integer.' unless id.is_a?(Integer) && id.positive?
    end

    def validate_state!
      return if VALID_TRANSITIONS.key?(state)

      raise ArgumentError, "State has to be one of: #{VALID_TRANSITIONS.keys.join(', ')}. Got: #{state}."
    end

    def validate_label!
      raise ArgumentError, 'Seat label cannot be blank' if label.nil?
    end

    def validate_until_time!
      raise ArgumentError, 'Held seat needs a valid hold time' if state == 'held' && until_time.nil?
      raise ArgumentError, 'Until_time has to be an instance of Time' if state == 'held' && !until_time.is_a?(Time)
      raise ArgumentError, 'Only held seat can have a hold time' if state != 'held' && !until_time.nil?
    end

    def validate_token!
      raise ArgumentError, 'Held seat needs a valid token' if state == 'held' && token.nil?
      raise ArgumentError, 'Only held seat can have a hold token' if state != 'held' && !token.nil?
    end

    def validate_price!
      return if price.nil?
      raise ArgumentError, 'Price has to be an instance of Money' unless price.is_a?(Money)
    end

    def normalize_token(token)
      return nil if token.nil? || token.to_s.strip.empty?

      token.to_s.strip
    end

    def normalize_label(label)
      return nil if label.nil? || label.to_s.strip.empty?

      label.to_s.strip
    end

    def normalize_state(state)
      return nil if state.nil? || state.to_s.strip.empty?

      state.to_s.strip.downcase
    end
  end
end
