# frozen_string_literal: true

RSpec.describe Mutant::Test do
  describe '.line_locations' do
    def apply
      described_class.line_locations(klass:, method_name: :test_b)
    end

    let(:klass) do
      Class.new do
        def self.to_s = 'ATest'

        def test_b = nil
      end
    end

    it 'returns the shared line with the name, and the line' do
      expect(apply).to eql(["#{__FILE__}:13[ATest#test_b]", "#{__FILE__}:13"])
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

  describe '.method_locations' do
    def apply
      described_class.method_locations(klass:, method_name: :test_b)
    end

    let(:line) { 47 }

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

  describe '#group_locations' do
    it 'defaults to none, as integrations may not know them' do
      expect(described_class.new(expressions: [], id: 'a', locations: []).group_locations).to eql([])
    end
  end

  describe '.class_locations' do
    def apply = described_class.class_locations(klass)

    let(:definition) { __LINE__ + 3 }

    let(:klass) do
      stub_const('GroupTest', Class.new do
        def setup = nil

        def test_a = nil

        define_method(:'test: b') { nil } # rubocop:disable Naming/MethodName

      private

        def helper = nil
      end)
    end

    it 'returns the constant and the methods that are not tests' do
      line = definition

      expect(apply.drop(1)).to eql(["#{__FILE__}:#{line + 1}", "#{__FILE__}:#{line + 9}"])
      expect(apply.first).to match(/:\d+\z/)
    end

    context 'when mutant has a constant with the same name' do
      before { described_class.const_set(:GroupTest, Class.new) }
      after  { described_class.__send__(:remove_const, :GroupTest) }

      it 'finds the constant of the class' do
        expect(apply.first).not_to start_with(__FILE__)
      end
    end

    context 'on a class of Ruby' do
      let(:klass) { Random }

      it { expect(apply).to eql([]) }
    end

    context 'on a class without a constant' do
      let(:klass) { Class.new { def self.name = 'Foo::#bar' } }

      it { expect(apply).to eql([]) }
    end

    context 'on a class named like the class under test' do
      let(:klass) { Class.new { def self.name = 'Mutant::Test' } }

      it { expect(apply).to eql([]) }
    end

    context 'on a class named like a constant that is not a class' do
      let(:klass) { Class.new { def self.name = 'Mutant::Test::TEST_METHOD::nested' } }

      it { expect(apply).to eql([]) }
    end

    context 'on an anonymous class' do
      let(:klass) { Class.new }

      it { expect(apply).to eql([]) }
    end
  end
end
