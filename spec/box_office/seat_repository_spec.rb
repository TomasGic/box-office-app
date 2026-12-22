# frozen_string_literal: true

RSpec.describe BoxOffice::SeatRepository do
  include_context 'with a schema and seed database'
  include_context 'with database seed helpers'
  let(:seat_finder) { BoxOffice::SeatFinder.new(db) }
  let(:seats) { described_class.new(db: db, finder: seat_finder) }

  describe '#for_event' do
    it 'finds 82 seats available for event Spanish Flamenco Evening' do
      id = db.execute("SELECT id FROM events WHERE name = 'Spanish Flamenco Evening'").first.fetch('id')
      result = seats.for_event(id)
      expect(result.size).to eq(82)
    end

    it 'raises ArgumentError when event_id is negative' do
      expect { seats.for_event(-6) }.to raise_error(ArgumentError, 'Event ID must be a positive integer')
    end

    it 'returns empty array when for non-existent event' do
      result = seats.for_event(999)
      expect(result).to be_empty
    end
  end

  describe '#hold' do
    let(:clock) { BoxOffice::FakeClock.new(Time.utc(2026, 11, 2, 18, 0, 0)) }

    it "changes seats 7 and 8 to 'held' and updates the database" do
      seats.hold(event_id: 1, seat_ids: [7, 8], token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))

      rows = db.execute('SELECT status FROM event_seats WHERE event_id = 1 AND seat_id in (7, 8)')
      expect(rows.size).to eq(2)
      expect(rows).to all(satisfy { |row| row.fetch('status') == 'held' })
    end

    it 'raises SeatUnavailableError when trying to hold seat that is already held' do
      seats.hold(event_id: 1, seat_ids: [1], token: 'abc', until_time: BoxOffice::HoldPolicy.expires_at(clock))
      expect do
        seats.hold(event_id: 1, seat_ids: [1, 2, 3], token: 'xyz', until_time: BoxOffice::HoldPolicy.expires_at(clock))
      end.to raise_error(BoxOffice::SeatUnavailableError, /Floor A-1/)

      rows = db.execute('SELECT status FROM event_seats WHERE event_id = 1 AND seat_id in (2, 3)')
      expect(rows.size).to eq(2)
      expect(rows).to all(satisfy { |row| row.fetch('status') == 'available' })
    end
  end
end
