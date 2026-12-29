# frozen_string_literal: true

RSpec.describe Mutant::Subject::AttributeReaders do
  describe '#include?' do
    def apply(name)
      described_class.new(raw:).include?(name)
    end

    let(:raw) do
      mixin  = Module.new { attr_reader :mixed_in }
      parent = Class.new { attr_accessor :inherited, :overridden }

      Class.new(parent) do
        extend T::Sig
        include mixin

        attr_reader :plain
        attr_writer :written
        attr_reader :hidden
        private :hidden
        alias_method :aliased, :plain
        define_method(:converted, &:to_s)

        sig { returns(Integer) }
        attr_reader :signed

        sig { returns(Integer) }
        def signed_method = 1

        def overridden = @overridden.to_s
      end
    end

    %i[plain hidden inherited mixed_in signed].each do |name|
      it "is true for the attribute reader #{name}" do
        expect(apply(name)).to be(true)
      end
    end

    {
      aliased:       'an alias, which reads another instance variable',
      converted:     'a method without a source location',
      missing:       'a method that does not exist',
      overridden:    'a method that overrides an attribute reader',
      signed_method: 'a method with a signature',
      to_s:          'a method implemented in C',
      written:       'an attribute that only has a writer'
    }.each do |name, description|
      it "is false for #{description}" do
        expect(apply(name)).to be(false)
      end
    end
  end
end
