# frozen_string_literal: true

RSpec.describe BoxOffice::Money do
  let(:money_eur) { described_class.new(cents: 4000, currency: 'EUR') }
  let(:money_usd) { described_class.new(cents: 5000, currency: 'USD') }

  it 'rejects cents that are not an integer' do
    expect do
      described_class.new(cents: 45.50, currency: 'EUR')
    end.to raise_error(ArgumentError, /Cents amount must be a non-negative integer/)
  end

  it 'rejects negative cents amount' do
    expect do
      described_class.new(cents: -4500)
    end.to raise_error(ArgumentError, /Cents amount must be a non-negative integer/)
  end

  it 'rejects currency that is nil' do
    expect do
      described_class.new(cents: 4000, currency: nil)
    end.to raise_error(ArgumentError, /Currency cannot be empty or nil/)
  end

  it 'turns currency passed as lowercase into uppercase' do
    money = described_class.new(cents: 2000, currency: 'eur')
    expect(money.currency).to eq('EUR')
  end

  it 'is frozen on initialization' do
    expect(money_eur).to be_frozen
  end

  it 'raises FrozenError when trying to mutate the money object' do
    expect { money_eur.instance_variable_set(:@cents, 2000) }.to raise_error(FrozenError)
    expect { money_eur.instance_variable_set(:@currency, 'USD') }.to raise_error(FrozenError)
  end

  it 'rejects currency that is an empty string' do
    expect do
      described_class.new(cents: 4000, currency: '')
    end.to raise_error(ArgumentError, /Currency cannot be empty or nil/)
  end

  it 'initializes with default currency EUR' do
    money = described_class.new(cents: 4500)
    expect(money.currency).to eq('EUR')
  end

  describe '#+' do
    it 'performs addition with another money object' do
      result = money_eur + money_eur
      expect(result).to be_an_instance_of(described_class)
      expect(result.cents).to eq(8000)
    end

    it 'raises error when adding two money objects with different currencies' do
      expect { money_eur + money_usd }.to raise_error(BoxOffice::CurrencyMismatchError, /Cannot add USD to EUR/)
    end

    it 'raises error when adding money object with an instance of different class' do
      not_money = 'not_money'
      expect { money_eur + not_money }.to raise_error(ArgumentError, /Cannot perform addition/)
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
      expect { money_eur - money_usd }.to raise_error(BoxOffice::CurrencyMismatchError, /Cannot subtract USD from EUR/)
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
      expect { money_eur * 3.5 }.to raise_error(ArgumentError, /Cannot multiply money by Float/)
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
      end.to raise_error(ArgumentError, /Percent should be an integer between 1 and 100 inclusive/)
    end

    it 'raises ArgumentError when percent value greater than 100 is passed' do
      expect do
        money_eur.percent_off(101)
      end.to raise_error(ArgumentError, /Percent should be an integer between 1 and 100 inclusive/)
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
      expect { money_eur == money_usd }.to raise_error(BoxOffice::CurrencyMismatchError, /Cannot compare USD with EUR/)
    end

    it 'returns false when comparing an instance of Money with an instance of other class using ==' do
      other = Class.new.new
      expect(money_eur == other).to be false
    end

    it 'raises ArgumentError when ordering an instance of Money against an instance of other class using <' do
      expect { money_eur < 5 }.to raise_error(ArgumentError, /comparison of BoxOffice::Money with 5 failed/)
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

    describe '#hash' do
      it 'produces the same hash integer for money objects with same cents and currency' do
        hash1 = described_class.new(cents: 2000, currency: 'EUR').hash
        hash2 = described_class.new(cents: 2000, currency: 'EUR').hash

        expect(hash1).to eq(hash2)
      end
    end

    describe '#eql?' do
      it 'returns true when called on two money objects with same cents and currency' do
        money1 = described_class.new(cents: 2000, currency: 'EUR')
        money2 = described_class.new(cents: 2000, currency: 'EUR')

        expect(money1.eql?(money2)).to be true
      end

      it 'returns false when comparing two money objects with same currency but different cents' do
        money1 = described_class.new(cents: 3000, currency: 'EUR')
        money2 = described_class.new(cents: 2000, currency: 'EUR')

        expect(money1.eql?(money2)).to be false
      end

      it 'returns false when comparing two money objects with same cents but different currencies' do
        money1 = described_class.new(cents: 2000, currency: 'EUR')
        money2 = described_class.new(cents: 2000, currency: 'USD')

        expect(money1.eql?(money2)).to be false
      end

      it 'ensures that equal money objects work as the same hash key' do
        hash = { described_class.new(cents: 2000, currency: 'EUR') => :a }
        expect(hash[described_class.new(cents: 2000, currency: 'EUR')] == :a).to be true
      end
    end
  end
end
