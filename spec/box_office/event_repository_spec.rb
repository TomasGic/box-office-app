# frozen_string_literal: true

RSpec.describe BoxOffice::EventRepository do
  include_context 'with a schema and seed database'
  include_context 'with database seed helpers'
  let(:events) { described_class.new(db) }

  describe '#all_upcoming' do
    it 'returns two concerts ordered by start date with soonest first' do
      clock = BoxOffice::FakeClock.new(Time.utc(2026, 12, 20, 20, 0))
      insert_event(venue: 'The Lantern Room', name: 'Soonest Event', start_time: (clock.now + 1).iso8601)
      result = events.all_upcoming(clock)
      expect(result).to be_an(Array)
      expect(result.size).to eq(3)
      expect(result.first.name).to eq('Soonest Event')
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
