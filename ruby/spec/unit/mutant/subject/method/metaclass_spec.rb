# frozen_string_literal: true

RSpec.describe Mutant::Subject::Method::Metaclass do
  let(:object) do
    described_class.new(
      config:     Mutant::Subject::Config::DEFAULT,
      context:,
      node:,
      visibility: :public
    )
  end

  let(:node) { s(:def, :foo, s(:args)) }

  let(:constant_scope) do
    Mutant::Context::ConstantScope::None.new
  end

  let(:context) do
    Mutant::Context.new(
      constant_scope:,
      scope:,
      source_path:    instance_double(Pathname)
    )
  end

  let(:scope) do
    Mutant::Scope.new(
      expression: instance_double(Mutant::Expression),
      raw:        Class.new do
          class << self
            def foo; end

            def name
              'Test'
            end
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

  describe '#mutations' do
    subject { object.mutations.map(&:source) }

    let(:node) { Unparser.parse('def foo; [@on_instance, @on_class]; end') }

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
      is_expected.to include("class << self\n  def foo\n    [@on_instance, on_class]\n  end\nend\n")
    end

    it 'does not use the attribute reader of another object' do
      expect(subject.grep(/(?<!@)on_instance/)).to eql([])
    end
  end

  describe '#source' do
    subject { object.source }

    it { is_expected.to eql("class << self\n  def foo\n  end\nend\n") }
  end
end
