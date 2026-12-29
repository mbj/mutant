# frozen_string_literal: true

RSpec.describe Mutant::Subject::Method::Instance do
  let(:object) do
    described_class.new(
      config:     Mutant::Subject::Config::DEFAULT,
      context:,
      node:,
      visibility: :private
    )
  end

  let(:node) { Unparser.parse('def foo; end') }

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
        attr_reader :bar

        def initialize
          @bar = :boo
        end

        def foo; end

        def self.name
          'Test'
        end
      end
    )
  end

  describe '#expression' do
    subject { object.expression }

    it { is_expected.to eql(parse_expression('Test#foo')) }

    it_behaves_like 'an idempotent method'
  end

  describe '#match_expression' do
    subject { object.match_expressions }

    it { is_expected.to eql(%w[Test#foo Test*].map(&method(:parse_expression))) }

    it_behaves_like 'an idempotent method'
  end

  describe '#prepare' do
    subject { object.prepare }

    it 'undefines method on scope' do
      expect { subject }
        .to change { scope.raw.method_defined?(:foo) }
        .from(true)
        .to(false)
    end

    it_behaves_like 'a command method'
  end

  describe '#post_insert' do
    subject { object.post_insert }

    it 'sets method visibility' do
      expect { subject }
        .to change { scope.raw.private_method_defined?(:foo) }
        .from(false)
        .to(true)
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
      is_expected.to include("def foo\n  [on_instance, @on_class]\nend")
    end

    it 'does not use the attribute reader of another object' do
      expect(subject.grep(/(?<!@)on_class/)).to eql([])
    end
  end

  describe '#source' do
    subject { object.source }

    it { is_expected.to eql("def foo\nend") }
  end
end

RSpec.describe Mutant::Subject::Method::Instance::Memoized do
  let(:object) do
    described_class.new(
      config:     Mutant::Subject::Config::DEFAULT,
      context:,
      node:,
      visibility: :public
    )
  end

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

  let(:node) { Unparser.parse('def baz; end') }

  shared_context 'memoizable scope setup' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        Class.new do
          include Unparser::Adamantium

          define_singleton_method(:name) { 'MemoizableClass' }

          def baz; end
          memoize :baz
        end
      )
    end
  end

  describe '#prepare' do
    include_context 'memoizable scope setup'

    subject { object.prepare }

    it 'undefines memoizer' do
      expect { subject }.to change { scope.raw.memoized?(:baz) }.from(true).to(false)
    end

    it 'undefines method on scope' do
      expect { subject }.to change { scope.raw.method_defined?(:baz) }.from(true).to(false)
    end

    it_behaves_like 'a command method'
  end

  describe '#mutations' do
    subject { object.mutations }

    let(:expected) do
      [
        Mutant::Mutation::Neutral.from_node(
          subject: object,
          node:    s(:begin, s(:def, :baz, s(:args), nil), memoize_node)
        ),
        Mutant::Mutation::Evil.from_node(
          subject: object,
          node:    s(:begin, s(:def, :baz, s(:args), s(:send, nil, :raise)), memoize_node)
        ),
        Mutant::Mutation::Evil.from_node(
          subject: object,
          node:    s(:begin, s(:def, :baz, s(:args), s(:zsuper)), memoize_node)
        )
      ].map(&:from_right)
    end

    let(:memoize_node) do
      s(:send, nil, :memoize, s(:sym, :baz))
    end

    context 'when Memoizable is included in scope' do
      include_context 'memoizable scope setup'

      it { is_expected.to eql(expected) }
    end
  end

  describe '#source' do
    subject { object.source }

    context 'when Memoizable is included in scope' do
      include_context 'memoizable scope setup'

      let(:source) { "def baz\nend\nmemoize(:baz)\n" }

      it { is_expected.to eql(source) }
    end
  end
end

RSpec.describe Mutant::Subject::Method::Instance::ModuleFunction do
  let(:object) do
    described_class.new(
      config:     Mutant::Subject::Config::DEFAULT,
      context:,
      node:,
      visibility: :private
    )
  end

  let(:node) { Unparser.parse('def qux; end') }

  let(:context) do
    Mutant::Context.new(
      constant_scope: Mutant::Context::ConstantScope::None.new,
      scope:,
      source_path:    instance_double(Pathname)
    )
  end

  let(:scope) do
    Mutant::Scope.new(
      expression: instance_double(Mutant::Expression),
      raw:        Module.new do
        module_function

        def qux = :original
      end
    )
  end

  describe '#prepare' do
    subject { object.prepare }

    it 'undefines method on scope' do
      expect { subject }
        .to change { scope.raw.private_method_defined?(:qux) }
        .from(true)
        .to(false)
    end

    it 'undefines method on singleton class' do
      expect { subject }
        .to change { scope.raw.respond_to?(:qux) }
        .from(true)
        .to(false)
    end

    it_behaves_like 'a command method'
  end

  describe '#post_insert' do
    subject { object.post_insert }

    before do
      object.prepare
      scope.raw.module_eval { def qux = :mutated }
    end

    it 'copies the inserted method onto the singleton class' do
      expect { subject }
        .to change { scope.raw.respond_to?(:qux) && scope.raw.qux }
        .from(false)
        .to(:mutated)
    end

    it 'makes the inserted method private' do
      expect { subject }
        .to change { scope.raw.private_method_defined?(:qux) }
        .from(false)
        .to(true)
    end

    it_behaves_like 'a command method'
  end
end
