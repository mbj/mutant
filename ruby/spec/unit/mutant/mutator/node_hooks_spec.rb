# frozen_string_literal: true

RSpec.describe Mutant::Mutator::Node do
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
