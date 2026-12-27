# frozen_string_literal: true

RSpec.describe BoxOffice::SeatRepository do
  include_context 'with a schema and seed database'
  include_context 'with database seed helpers'
  let(:seat_finder) { BoxOffice::SeatFinder.new(db) }
  let(:seats) { described_class.new(db: db, finder: seat_finder) }
  let(:clock) { BoxOffice::FakeClock.new(Time.utc(2026, 11, 2, 18, 0, 0)) }
  let(:expires_at) { BoxOffice::HoldPolicy.expires_at(clock) }

  describe '#for_event' do
    it 'finds 82 seats available for event Spanish Flamenco Evening' do
      id = db.execute("SELECT id FROM events WHERE name = 'Spanish Flamenco Evening'").first.fetch('id')
      result = seats.for_event(id)
      expect(result.size).to eq(82)

      seat = result.first
      expect(seat).to be_a(BoxOffice::EventSeat)
      expect(seat.price).to be_a(BoxOffice::Money)
    end

    it 'raises ArgumentError when event_id is negative' do
      expect { seats.for_event(-6) }.to raise_error(ArgumentError, 'Event ID must be a positive integer')
    end

    it 'raises NotFoundError for a non-existent event' do
      expect { seats.for_event(999) }.to raise_error(BoxOffice::NotFoundError)
    end
  end

  describe '#hold' do
    it "changes selected seats' status to 'held' and updates the database" do
      seats.hold(event_id: 1, event_seat_ids: [7, 8], token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))
      held_seats = [seats.for_event(1).find { |seat| seat.id == 7 }, seats.for_event(1).find { |seat| seat.id == 8 }]
      expect(held_seats).to all(satisfy { |seat| seat.state == 'held' })
      rows = query_seats_status(event_id: 1, event_seat_ids: [7, 8])
      expect(rows).to all(satisfy { |row| row.fetch('status') == 'held' })
    end

    it 'holds a seat that for_event returned, for the event 2' do
      seat = seats.for_event(2).first
      seats.hold(event_id: 2, event_seat_ids: [seat.id], token: 'abc', until_time: expires_at)
      expect(seats.for_event(2).first.state).to eq('held')
      rows = query_seats_status(event_id: 2, event_seat_ids: [seat.id])
      expect(rows).to all(satisfy { |row| row.fetch('status') == 'held' })
    end

    it 'raises SeatUnavailableError when trying to hold a seat that is already held' do
      seats.hold(event_id: 1, event_seat_ids: [1], token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))
      expect do
        seats.hold(event_id: 1, event_seat_ids: [1, 2, 3], token: 'xyz', until_time: BoxOffice::HoldPolicy.expires_at(clock))
      end.to raise_error(BoxOffice::SeatUnavailableError, /Floor A-1/)

      # checking that the other two seats are still available
      rows = query_seats_status(event_id: 1, event_seat_ids: [2, 3])
      expect(rows.size).to eq(2)
      expect(rows).to all(satisfy { |row| row.fetch('status') == 'available' })
    end

    it 'raises SeatUnavailableError and holds nothing when a seat is taken between a read and the database update' do
      stale_seats = seat_finder.get_event_seats(event_id: 1, event_seat_ids: [8, 9])
      seats.hold(event_id: 1, event_seat_ids: [9], token: 'abc', until_time: expires_at)
      allow(seat_finder).to receive(:get_event_seats).and_return(stale_seats)
      expect do
        seats.hold(event_id: 1, event_seat_ids: [8, 9], token: 'xyz', until_time: expires_at)
      end.to raise_error(BoxOffice::SeatUnavailableError, /Floor A-9 is no longer available/)
      rows = query_seats_status(event_id: 1, event_seat_ids: [8])
      expect(rows).to all(satisfy { |row| row.fetch('status') == 'available' })
    end

    it 'raises NotFoundError when some event seat ids are not found in the database' do
      expect do
        seats.hold(event_id: 1, event_seat_ids: [9, 99], token: 'abc', until_time: expires_at)
      end.to raise_error(BoxOffice::NotFoundError, /Not every seat is in event/)
      expect(seats.for_event(1).find { |seat| seat.id == 9 }.state).to eq('available')
    end

    it 'raises ArgumentError if token is nil' do
      expect do
        seats.hold(event_id: 1, event_seat_ids: [1, 2, 3], token: nil, until_time: BoxOffice::HoldPolicy.expires_at(clock))
      end.to raise_error(ArgumentError, /must be a non-empty string/)
    end

    it 'raises ArgumentError if token is an empty string' do
      expect do
        seats.hold(event_id: 1, event_seat_ids: [1, 2, 3], token: '', until_time: BoxOffice::HoldPolicy.expires_at(clock))
      end.to raise_error(ArgumentError, /must be a non-empty string/)
    end

    it 'raises ArgumentError if until_time is nil' do
      expect do
        seats.hold(event_id: 1, event_seat_ids: [1, 2, 3], token: 'abc', until_time: nil)
      end.to raise_error(ArgumentError, /must be an instance of Time/)
    end
  end

  describe '#release' do
    before do
      seats.hold(event_id: 1, event_seat_ids: [1, 2, 3], token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))
    end

    it "changes the event seats' state to 'available' and updates database" do
      expect(seats.release(ids: [1, 2, 3], token: 'abc')).to eq(3)

      rows = query_seats_status(event_id: 1, event_seat_ids: [1, 2, 3])
      expect(rows.size).to eq(3)
      expect(rows).to all(satisfy { |row| row.fetch('status') == 'available' })
    end

    it 'releases 0 seats (all seats remain held) if tokens do not match' do
      expect(seats.release(ids: [1, 2, 3], token: 'xyz')).to eq(0)

      rows = query_seats_status(event_id: 1, event_seat_ids: [1, 2, 3])
      expect(rows.size).to eq(3)
      expect(rows).to all(satisfy { |row| row.fetch('status') == 'held' })
    end
  end

  describe '#release_expired' do
    it 'releases seats that have expired' do
      seats.hold(event_id: 1, event_seat_ids: [1, 2, 3], token: 'abc', until_time: Time.utc(2026, 11, 2, 18, 10, 0))
      seats.hold(event_id: 1, event_seat_ids: [4, 5, 6], token: 'xyz', until_time: Time.utc(2026, 11, 2, 18, 20, 0))
      clock.advance(600) # clock advances by 10 minutes, so only the seats 1, 2, 3 should expire
      expect(seats.release_expired(clock)).to eq(3)

      expired_rows = query_seats_status(event_id: 1, event_seat_ids: [1, 2, 3])
      still_held_rows = query_seats_status(event_id: 1, event_seat_ids: [4, 5, 6])
      expect(expired_rows).to all(satisfy { |row| row.fetch('status') == 'available' })
      expect(still_held_rows).to all(satisfy { |row| row.fetch('status') == 'held' })
    end
  end
end
