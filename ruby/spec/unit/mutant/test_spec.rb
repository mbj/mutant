# frozen_string_literal: true

RSpec.describe Mutant::Test do
  describe '.method_locations' do
    def apply
      described_class.method_locations(klass:, method_name: :test_b)
    end

    let(:line) { 15 }

    let(:klass) do
      Class.new do
        def self.to_s = 'ATest'

        def test_b = nil
      end
    end

    it 'returns the shared line with the name, the line and the file' do
      expect(apply).to eql(
        [
          "#{__FILE__}:#{line}[ATest#test_b]",
          "#{__FILE__}:#{line}",
          __FILE__
        ]
      )
    end

    context 'on a method without a source location' do
      let(:klass) do
        Class.new do
          def self.to_s = 'ATest'

          define_method(:test_b, &:itself)
        end
      end

      it 'returns the name' do
        expect(apply).to eql(%w[ATest#test_b])
      end
    end
  end
end
