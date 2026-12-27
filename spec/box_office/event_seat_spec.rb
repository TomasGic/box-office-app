# frozen_string_literal: true

RSpec.describe BoxOffice::EventSeat do
  let(:event_seat) { described_class.new(id: 7, label: 'Floor A-3', state: 'available', price: money) }
  let(:money) { BoxOffice::Money.new(cents: 2500) }

  describe '#initialize' do
    it 'does not allow instantiating an event seat with negative id' do
      expect do
        described_class.new(id: -7, label: 'Floor A-3', state: 'available', price: money)
      end.to raise_error(ArgumentError, /ID has to be a positive integer/)
    end

    it 'does not allow instantiating an event seat with a string id' do
      expect do
        described_class.new(id: '7', label: 'Floor A-3', state: 'available', price: money)
      end.to raise_error(ArgumentError, /ID has to be a positive integer/)
    end

    it 'does not allow instantiating an event with an event seat with id of nil' do
      expect do
        described_class.new(id: nil, label: 'Floor A-3', state: 'available', price: money)
      end.to raise_error(ArgumentError, /ID cannot be nil/)
    end

    it 'does not allow instantiating an event seat with invalid state' do
      expect do
        described_class.new(id: 7, label: 'Floor A-3', state: 'flying', price: money)
      end.to raise_error(ArgumentError, /State has to be one of: available, held, sold. Got: flying./)
    end

    it 'does not allow instantiating an event seat with held state and no token' do
      expect do
        described_class.new(id: 7, label: 'Floor A-3', state: 'held', price: money)
      end.to raise_error(ArgumentError, /Held seat needs a valid token/)
    end

    it 'does not allow instantiating an event seat with held state, valid token, but no until_time' do
      expect do
        described_class.new(id: 7, label: 'Floor A-3', state: 'held', token: 'abc', price: money)
      end.to raise_error(ArgumentError, /Held seat needs a valid hold time/)
    end

    it 'does not allow instantiating an event seat with blank label' do
      expect do
        described_class.new(id: 7, label: '', state: 'available', price: money)
      end.to raise_error(ArgumentError, /Seat label cannot be blank/)
    end

    it 'does not allow instantiating an event seat with a price that is not an instance of Money' do
      expect do
        described_class.new(id: 7, label: 'Floor A-3', state: 'available', price: 2500)
      end.to raise_error(ArgumentError, /Price has to be an instance of Money/)
    end

    it 'normalizes token correctly upon initialization' do
      seat = described_class.new(
        id: 7, label: 'Floor A-3', state: 'held', price: money, token: 123, until_time: Time.utc(2026, 11, 2, 18, 42)
      )

      expect(seat.token).to eq('123')
    end

    it 'does not allow instantiating an event seat with time as a string' do
      expect do
        described_class.new(id: 7, label: 'Floor A-3', state: 'held', price: money, token: 'abc', until_time: '20:30')
      end.to raise_error(ArgumentError, /Until_time has to be an instance of Time/)
    end

    it 'does not allow instantiating an event seat with available state and a hold time' do
      expect do
        described_class.new(id: 7, label: 'Floor A-3', price: money, state: 'available',
                            until_time: Time.utc(2026, 11, 2, 18, 42))
      end.to raise_error(ArgumentError, /Only held seat can have a hold time/)
    end
  end

  describe '#hold' do
    context 'when token is valid' do
      before do
        event_seat.hold(token: 'abc', until_time: Time.utc(2026, 11, 2, 18, 42))
      end

      it 'changes state to held when seat is available' do
        expect(event_seat.state).to eq('held')
        expect(event_seat.held?).to be true
      end

      it 'assigns a hold token to the event seat object' do
        expect(event_seat.token).to eq('abc')
      end

      it 'raises InvalidTransitionError when called on an event seat that is already held' do
        expect do
          event_seat.hold(token: 'abc', until_time: Time.utc(2026, 11, 2, 18, 42))
        end.to raise_error(BoxOffice::InvalidTransitionError, /cannot go from held to held/)
      end
    end

    context 'when token is invalid' do
      it 'leaves the seat available when the hold fails' do
        expect do
          event_seat.hold(token: nil, until_time: Time.utc(2026, 11, 2, 18, 42))
        end.to raise_error(ArgumentError, /Held seat needs a valid token/)

        expect(event_seat.state).to eq('available')
        expect(event_seat.token).to be_nil
      end
    end
  end

  describe '#sell' do
    context 'when token is a string' do
      before do
        event_seat.hold(token: 'abc', until_time: Time.utc(2026, 11, 2, 18, 42))
      end

      it 'changes state to sold if token argument matches current hold token' do
        event_seat.sell(token: 'abc')
        expect(event_seat.token).to be_nil
        expect(event_seat.state).to eq('sold')
        expect(event_seat.until_time).to be_nil
      end

      it 'raises InvalidTransitionError if token argument does not match current hold token' do
        expect do
          event_seat.sell(token: 'def')
        end.to raise_error(BoxOffice::InvalidTransitionError, /Seat Floor A-3 is held by another visitor/)
        expect(event_seat.state).to eq('held')
      end

      it 'raises ArgumentError if token argument is nil' do
        expect do
          event_seat.sell(token: nil)
        end.to raise_error(ArgumentError, /Token cannot be nil or empty/)
        expect(event_seat.state).to eq('held')
      end

      it 'raises InvalidTransition error if called on event seat object with available state' do
        event_seat_available = described_class.new(id: 7, label: 'Floor A-3', state: 'available', price: money)
        expect do
          event_seat_available.sell(token: 'abc')
        end.to raise_error(BoxOffice::InvalidTransitionError, /cannot go from available to sold/)
      end

      it 'cannot sell the same event seat twice' do
        event_seat.sell(token: 'abc')
        expect do
          event_seat.sell(token: 'abc')
        end.to raise_error(BoxOffice::InvalidTransitionError, /cannot go from sold to sold/)
      end

      it 'cannot hold the seat that was already sold' do
        event_seat.sell(token: 'abc')
        expect(event_seat.state).to eq('sold')
        expect do
          event_seat.hold(token: 'abc', until_time: Time.utc(2026, 11, 2, 18, 42))
        end.to raise_error(BoxOffice::InvalidTransitionError, /cannot go from sold to held/)
      end
    end

    context 'when token is an integer' do
      it 'sells with the same token that held the seat even if it is not a string' do
        event_seat.hold(token: 123, until_time: Time.utc(2026, 11, 2, 18, 42))
        event_seat.sell(token: 123)
        expect(event_seat.sold?).to be true
      end
    end
  end

  describe '#release' do
    it "changes event seat object's state from held back to available" do
      event_seat.hold(token: 'abc', until_time: Time.utc(2026, 11, 2, 18, 42))
      event_seat.release
      expect(event_seat.state).to eq('available')
      expect(event_seat.token).to be_nil
      expect(event_seat.until_time).to be_nil
    end

    it 'raises InvalidTransitionError when event seat is already sold' do
      event_seat.hold(token: 'abc', until_time: Time.utc(2026, 11, 2, 18, 42))
      event_seat.sell(token: 'abc')
      expect do
        event_seat.release
      end.to raise_error(BoxOffice::InvalidTransitionError, /cannot go from sold to available/)
    end
  end

  describe '#available?' do
    it 'is true for a new seat' do
      expect(event_seat.available?).to be true
    end
  end

  describe '#expired?' do
    context 'when examples need a clock object' do
      let(:clock) { BoxOffice::FakeClock.new(Time.utc(2026, 11, 2, 18, 0, 0)) }

      it 'returns true when seat is held and held time (10 minutes) has elapsed' do
        event_seat.hold(token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))

        clock.advance((10 * 60) + 1)
        expect(event_seat.expired?(clock)).to be true
      end

      it 'returns false when seat is held and held time has not yet elapsed' do
        event_seat.hold(token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))

        clock.advance((10 * 60) - 1)
        expect(event_seat.expired?(clock)).to be false
      end

      it 'makes the seat expired at 10:00 held time' do
        event_seat.hold(token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))

        clock.advance(10 * 60) # clock moves exactly 10:00 minutes forward
        expect(event_seat.expired?(clock)).to be true
      end

      it 'returns false when called on a seat that is available' do
        expect(event_seat.expired?(clock)).to be false
      end

      it 'returns false when called on a seat that has been sold even after held time has passed' do
        event_seat.hold(token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))
        event_seat.sell(token: 'abc')
        clock.advance(11 * 60)
        expect(event_seat.expired?(clock)).to be false
      end

      it 'raises ArgumentError when clock does not respond to #now' do
        event_seat.hold(token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))
        expect { event_seat.expired?('not-a-clock') }.to raise_error(ArgumentError, /Clock must respond to #now/)
      end
    end
  end
end
