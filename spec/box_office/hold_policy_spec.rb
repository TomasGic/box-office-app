# frozen_string_literal: true

RSpec.describe BoxOffice::HoldPolicy do
  describe '.validate!' do
    it 'raises HoldLimitError when number of held seats is 0' do
      held_seat_count = 0
      expect do
        described_class.validate!(seat_count: held_seat_count)
      end.to raise_error(BoxOffice::HoldLimitError)
    end

    it 'raises HoldLimitError when number of held seats is 7' do
      held_seat_count = 7
      expect do
        described_class.validate!(seat_count: held_seat_count)
      end.to raise_error(BoxOffice::HoldLimitError)
    end

    it 'raises ArgumentError when number of held seats is negative' do
      held_seat_count = -7
      expect do
        described_class.validate!(seat_count: held_seat_count)
      end.to raise_error(ArgumentError, /Seat count must be a non-negative integer/)
    end

    it 'validates 1 held seat without raising error' do
      held_seat_count = 1
      expect do
        described_class.validate!(seat_count: held_seat_count)
      end.not_to raise_error
    end

    it 'validates 6 held seats without raising error' do
      held_seat_count = 6
      expect do
        described_class.validate!(seat_count: held_seat_count)
      end.not_to raise_error
    end
  end
end
