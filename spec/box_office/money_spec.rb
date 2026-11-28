# frozen_string_literal: true

RSpec.describe BoxOffice::Money do
  let(:money_eur) { described_class.new(cents: 4000, currency: 'EUR') }
  let(:money_usd) { described_class.new(cents: 5000, currency: 'USD') }

  it 'rejects cents that are not an integer' do
    expect do
      described_class.new(cents: 45.50, currency: 'EUR')
    end.to raise_error(ArgumentError)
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
end
