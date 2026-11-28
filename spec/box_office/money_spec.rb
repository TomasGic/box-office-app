# frozen_string_literal: true

RSpec.describe BoxOffice::Money do
  let(:money_eur) { described_class.new(cents: 4000, currency: 'EUR') }
  let(:money_usd) { described_class.new(cents: 5000, currency: 'USD') }

  it 'rejects cents that are not an integer' do
    expect do
      described_class.new(cents: 45.50, currency: 'EUR')
    end.to raise_error(ArgumentError)
  end

  it 'rejects currency that is nil' do
    expect do
      described_class.new(cents: 4000, currency: nil)
    end.to raise_error(ArgumentError, /Currency cannot be empty or nil/)
  end

  it 'rejects currency that is an empty string' do
    expect do
      described_class.new(cents: 4000, currency: '')
    end.to raise_error(ArgumentError, /Currency cannot be empty or nil/)
  end

  describe '#+' do
    it 'performs addition with another money object' do
      result = money_eur + money_eur
      expect(result).to be_an_instance_of(described_class)
      expect(result.cents).to eq(8000)
    end

    it 'raises error when adding two money objects with different currencies' do
      expect { money_eur + money_usd }.to raise_error(BoxOffice::CurrencyMismatchError)
    end
  end

  describe '#-' do
    it 'performs subtraction by another money object' do
      money_eur2 = described_class.new(cents: 5000, currency: 'EUR')
      result = money_eur2 - money_eur
      expect(result).to be_an_instance_of(described_class)
      expect(result.cents).to eq(1000)
    end

    it 'raises error when subtracting a money object from another money object with a different currency' do
      expect { money_eur - money_usd }.to raise_error(BoxOffice::CurrencyMismatchError)
    end
  end

  describe '#*' do
    it 'performs multiplication by an integer' do
      result = money_eur * 3
      expect(result.cents).to eq(12_000)
    end

    it 'performs multiplication cummutatively (integer * money)' do
      result = 3 * money_eur
      expect(result.cents).to eq(12_000)
    end

    it 'raises error when multiplier is a Float' do
      expect { money_eur * 3.5 }.to raise_error(TypeError, /cannot multiply money by Float/)
    end
  end

  describe '#percent_off' do
    it 'returns new money object with cents amounts reduced by the percent value' do
      result = money_eur.percent_off(50)
      expect(result.cents).to eq(2000)
    end

    it 'rounds the cents amount up if it lands exactly on half the cent' do
      money = described_class.new(cents: 4001, currency: 'EUR')
      result = money.percent_off(50)
      expect(result.cents).to eq(2001)
    end

    it 'raises ArgumentError when negative percent value is passed' do
      expect do
        money_eur.percent_off(-30)
      end.to raise_error(ArgumentError, /percent should be an integer between 1 and 100 inclusive/)
    end

    it 'raises ArgumentError when percent value greater than 100 is passed' do
      expect do
        money_eur.percent_off(101)
      end.to raise_error(ArgumentError, /percent should be an integer between 1 and 100 inclusive/)
    end
  end

  describe '#<=>' do
    it 'correctly compares two distinct money objects with the same currency' do
      money1 = described_class.new(cents: 2000, currency: 'USD')
      money2 = described_class.new(cents: 2000, currency: 'USD')
      money3 = described_class.new(cents: 3000, currency: 'USD')
      expect(money1 == money2).to be true
      expect(money1 < money3).to be true
    end

    it 'raises CurrencyMismatchError when comparing money objects different currencies' do
      expect { money_eur == money_usd }.to raise_error(BoxOffice::CurrencyMismatchError)
    end

    it 'raises ArgumentError when comparing an instance of Money with an instance of other class' do
      other = Class.new.new
      expect do
        money_eur == other
      end.to raise_error(ArgumentError, /cannot compare instance of BoxOffice::Money with instance of/)
    end

    describe '#zero?' do
      it 'returns true if cents attribute is 0' do
        money = described_class.new(cents: 0, currency: 'EUR')
        expect(money.zero?).to be true
      end
    end

    describe '#to_s' do
      it 'returns a string representation of the cents amount with the currency symbol' do
        money = described_class.new(cents: 1499, currency: 'EUR')
        money_string = money.to_s
        expect(money_string).to eq('€14.99')
      end
    end
  end
end
