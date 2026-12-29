# frozen_string_literal: true

aggregate = Hash.new { |hash, key| hash[key] = [] }

Mutant::Meta::Example::ALL
  .each_with_object(aggregate) do |example, agg|
    example.types.each do |type|
      agg[Mutant::Mutator::Node::REGISTRY.lookup(type)] << example
    end
  end

aggregate.each do |mutator, examples|
  RSpec.describe mutator, mutant_expression: 'Mutant::Mutator::Node*' do
    it 'generates expected mutations' do
      examples.each do |example|
        verification = example.verification
        fail verification.error_report unless verification.success?
      end
    end
  end
end

RSpec.describe Mutant::Mutator::Node do
  describe '.handle', mutant_expression: %w[Mutant::Mutator::Node.handle Mutant::Mutator::Node.mutate] do
    subject do
      Class.new(described_class) do
        const_set(:REGISTRY, Mutant::Registry.new(->(_) { fail }))

        handle :send

        def dispatch
          emit(parent)
        end
      end
    end

    it 'should register mutator' do
      expect(
        subject.mutate(
          attribute_readers: Set.new,
          config:            Mutant::Mutation::Config::DEFAULT,
          node:              s(:send),
          parent:            s(:parent)
        )
      ).to eql([s(:parent)].to_set)
    end
  end

  describe 'internal DSL' do
    let(:klass) do
      Class.new(described_class) do
        children(:left, :right)

        def dispatch
          left
          emit_left(s(:int, 1))
          emit_left_mutations
          emit_right_mutations do |node|
            node.eql?(s(:nil))
          end
        end
      end
    end

    def apply
      klass.call(
        attribute_readers: Set.new,
        config:            Mutant::Mutation::Config::DEFAULT,
        input:             s(:and, s(:true), s(:true)),
        local_variables:   Set.new,
        parent:            nil,
        subject:           nil
      )
    end

    specify do
      expect(apply).to eql(
        [
          s(:and, s(:false), s(:true)),
          s(:and, s(:int, 1), s(:true))
        ].to_set
      )
    end
  end

  describe '.mutate', mutant_expression: 'Mutant::Mutator::Node*' do
    def apply
      described_class.mutate(
        attribute_readers: Set.new,
        config:,
        node:
      )
    end

    let(:node) { s(:true) }

    let(:config) do
      Mutant::Mutation::Config::DEFAULT.with(
        ignore_patterns: [ignore_pattern]
      )
    end

    context 'ignore pattern matching node' do
      let(:ignore_pattern) { Mutant::AST::Pattern.parse('true').from_right }

      context 'on direct match' do
        it 'returns no mutations' do
          expect(apply).to eql(Set.new)
        end
      end

      context 'on begin match' do
        let(:node) do
          s(:begin, s(:true), s(:int, 1))
        end

        it 'returns expected mutations' do
          expect(apply).to eql(
            [
              s(:begin, s(:true), s(:nil)),
              s(:begin, s(:true), s(:int, 0)),
              s(:begin, s(:true), s(:int, 2)),
              s(:begin, s(:true), s(:int, 167))
            ].to_set
          )
        end
      end

      context 'on begin match' do
        let(:node) do
          s(:begin, s(:int, 1), s(:true))
        end

        it 'returns expected mutations' do
          expect(apply).to eql(
            [
              s(:begin, s(:nil), s(:true)),
              s(:begin, s(:int, 0), s(:true)),
              s(:begin, s(:int, 2), s(:true)),
              s(:begin, s(:int, 167), s(:true))
            ].to_set
          )
        end
      end

      context 'on indirect single child match' do
        let(:node) do
          s(:def, :foo, s(:args), s(:true))
        end

        context 'on match' do
          it 'returns no ignored mutations' do
            expect(apply).to eql(
              [
                s(:def, :foo, s(:args), s(:send, nil, :raise)),
                s(:def, :foo, s(:args), s(:zsuper))
              ].to_set
            )
          end
        end

        context 'on non match' do
          let(:node) do
            s(:def, :foo, s(:args), s(:send, nil, :bar))
          end

          let(:expected) do
            [
              s(:def, :foo, s(:args), nil),
              s(:def, :foo, s(:args), s(:nil)),
              s(:def, :foo, s(:args), s(:send, nil, :raise)),
              s(:def, :foo, s(:args), s(:zsuper))
            ].to_set
          end

          it 'returns all mutations' do
            expect(apply).to eql(expected)
          end
        end
      end

      context 'on indirect multiple child match' do
        let(:node) do
          s(:def, :foo, s(:args), s(:begin, s(:true), s(:false)))
        end

        it 'returns no ignored mutations' do
          expect(apply).to eql(
            [
              s(:def, :foo, s(:args), s(:send, nil, :raise)),
              s(:def, :foo, s(:args), s(:zsuper)),
              s(:def, :foo, s(:args), s(:begin, s(:true), s(:true)))
            ].to_set
          )
        end
      end
    end

    context 'ignore pattern not matching node' do
      let(:ignore_pattern) { Mutant::AST::Pattern.parse('false').from_right }

      it 'returns no mutations' do
        expect(apply).to eql([s(:false)].to_set)
      end
    end

  end

  describe '.mutate with hooks', mutant_expression: 'Mutant::Mutator::Node.mutate' do
    def apply
      described_class.mutate(attribute_readers: Set.new, config:, node:, subject: mutated)
    end

    let(:config) { Mutant::Mutation::Config::DEFAULT.with(hooks:) }
    let(:node)   { s(:and, s(:true), s(:self))                    }

    let(:mutated) { instance_double(Mutant::Subject, identification: 'some-subject') }

    let(:hooks) do
      Mutant::Hooks::Builder.new
        .register(:mutate_node) { |node:, **| node.type.equal?(:true) ? [s(:str, 'a')] : [] }
        .register(:mutate_node) { |node:, **| node.type.equal?(:self) ? [s(:int, 1)] : [] }
        .to_hooks
    end

    it 'adds the mutations of each node' do
      without_hooks = described_class.mutate(
        attribute_readers: Set.new,
        config:            Mutant::Mutation::Config::DEFAULT,
        node:
      )

      expect(apply).to be_superset(without_hooks)
      expect(apply - without_hooks).to eql(
        [
          s(:and, s(:str, 'a'), s(:self)),
          s(:and, s(:true), s(:int, 1))
        ].to_set
      )
    end

    it 'mutates with the attribute readers and the local variables of the node' do
      node      = s(:begin, s(:lvasgn, :a, s(:nil)), s(:ivar, :@a), s(:ivar, :@b))
      mutations = described_class.mutate(attribute_readers: %i[b].to_set, config:, node:)

      expect(mutations).to include(
        s(:begin, s(:lvasgn, :a, s(:nil)), s(:lvar, :a), s(:ivar, :@b)),
        s(:begin, s(:lvasgn, :a, s(:nil)), s(:ivar, :@a), s(:send, nil, :b))
      )
    end

    it 'passes the subject for every node' do
      subjects = []
      hooks    = Mutant::Hooks::Builder.new.register(:mutate_node) { |subject:, **| subjects << subject; [] }.to_hooks
      described_class.mutate(attribute_readers: Set.new, config: config.with(hooks:), node:, subject: mutated)

      expect(subjects).to eql([mutated, mutated, mutated])
    end

    it 'passes the subject below nodes that have several mutators' do
      subjects = []
      hooks    = Mutant::Hooks::Builder.new.register(:mutate_node) { |subject:, **| subjects << subject; [] }.to_hooks
      node     = s(:send, s(:true), :==, s(:self))
      described_class.mutate(attribute_readers: Set.new, config: config.with(hooks:), node:, subject: mutated)

      expect(subjects.uniq).to eql([mutated])
    end

    context 'that return a mutation that mutant generates itself' do
      let(:node) { s(:true) }

      let(:hooks) do
        Mutant::Hooks::Builder.new.register(:mutate_node) { |**| [s(:false), s(:self)] }.to_hooks
      end

      it 'does not add it again' do
        expect(apply).to eql([s(:false), s(:self)].to_set)
      end
    end

    context 'when an ignore pattern matches a node' do
      let(:config) { super().with(ignore_patterns: [Mutant::AST::Pattern.parse('self').from_right]) }

      it 'does not run them for the node' do
        expect(apply).to include(s(:and, s(:str, 'a'), s(:self)))
        expect(apply).not_to include(s(:and, s(:true), s(:int, 1)))
      end
    end
  end
end
