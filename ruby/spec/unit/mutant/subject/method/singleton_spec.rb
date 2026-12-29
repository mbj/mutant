# frozen_string_literal: true

RSpec.describe Mutant::Subject::Method::Singleton do
  let(:object) do
    described_class.new(
      config:     Mutant::Subject::Config::DEFAULT,
      context:,
      node:,
      visibility: :private
    )
  end

  let(:node) { s(:defs, s(:self), :foo, s(:args)) }

  let(:constant_scope) do
    Mutant::Context::ConstantScope::None.new
  end

  let(:context) do
    Mutant::Context.new(constant_scope:, scope:, source_path: instance_double(Pathname))
  end

  let(:scope) do
    Mutant::Scope.new(
      expression: instance_double(Mutant::Expression),
      raw:        Class.new do
        def self.foo; end

        def self.name
          'Test'
        end
      end
    )
  end

  describe '#expression' do
    subject { object.expression }

    it { is_expected.to eql(parse_expression('Test.foo')) }

    it_behaves_like 'an idempotent method'
  end

  describe '#match_expression' do
    subject { object.match_expressions }

    it { is_expected.to eql(%w[Test.foo Test*].map(&method(:parse_expression))) }

    it_behaves_like 'an idempotent method'
  end

  describe '#prepare' do

    subject { object.prepare }

    it 'undefines method on scope' do
      expect { subject }.to change { scope.raw.public_methods.include?(:foo) }.from(true).to(false)
    end

    it_behaves_like 'a command method'
  end

  describe '#post_insert' do
    subject { object.post_insert }

    it 'sets method visibility' do
      expect { subject }
        .to change { scope.raw.private_methods.include?(:foo) }
        .from(false)
        .to(true)
    end

    it_behaves_like 'a command method'
  end

  describe '#mutations' do
    subject { object.mutations.map(&:source) }

    let(:node) { Unparser.parse('def self.foo; [@on_instance, @on_class]; end') }

    let(:scope) do
      super().with(
        raw: Class.new do
          attr_reader :on_instance

          class << self
            attr_reader :on_class
          end
        end
      )
    end

    it 'mutates an instance variable to the attribute reader of the same object' do
      is_expected.to include("def self.foo\n  [@on_instance, on_class]\nend")
    end

    it 'does not use the attribute reader of another object' do
      expect(subject.grep(/(?<!@)on_instance/)).to eql([])
    end
  end

  describe '#source' do
    subject { object.source }

    it { is_expected.to eql("def self.foo\nend") }
  end
end
