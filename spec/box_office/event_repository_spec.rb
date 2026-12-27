# frozen_string_literal: true

RSpec.describe BoxOffice::EventRepository do
  include_context 'with a schema and seed database'
  include_context 'with database seed helpers'
  let(:events) { described_class.new(db) }

  describe '#all_upcoming' do
    it 'returns three upcoming concerts ordered by start date with soonest first' do
      clock = BoxOffice::FakeClock.new(Time.utc(2026, 12, 20, 20, 0))

      # We insert a new event that starts 1 second from the current time.
      # At this point the database has already been seeded with two upcoming events and one event from the past.
      # We expect #all_upcoming to return an array of three events, with the last inserted event being the 1st element.
      insert_event(venue: 'The Lantern Room', name: 'Soonest Event', start_time: (clock.now + 1).iso8601)
      result = events.all_upcoming(clock)
      expect(result).to be_an(Array)
      expect(result.size).to eq(3)
      expect(result.first.name).to eq('Soonest Event')
    end

    it 'returns an empty array when no upcoming events are found' do
      clock = BoxOffice::FakeClock.new(Time.utc(2100, 12, 20, 20, 0))
      expect(events.all_upcoming(clock)).to eq([])
    end
  end

  describe '#find' do
    it 'finds the correct event by id' do
      id = db.execute("SELECT id FROM events WHERE name = 'Spanish Flamenco Evening'").first.fetch('id')
      result = events.find(id)
      expect(result.name).to eq('Spanish Flamenco Evening')
    end

    it 'raises NotFoundError if a non-existent id is passed' do
      expect { events.find(999) }.to raise_error(BoxOffice::NotFoundError)
    end
  end
end
