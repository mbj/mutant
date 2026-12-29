# frozen_string_literal: true

RSpec.describe Mutant::Mutation do
  let(:mutation_class) do
    Class.new(Mutant::Mutation) do
      const_set(:SYMBOL, 'test')
      const_set(:TEST_PASS_SUCCESS, true)
    end
  end

  let(:context)   { instance_double(Mutant::Context) }
  let(:kernel)    { instance_double(Kernel)          }
  let(:node)      { s(:nil)                          }
  let(:root_node) { s(:int, 1)                       }

  let(:object) do
    mutation_class.from_node(subject: mutation_subject, node:).from_right
  end

  let(:mutation_subject) do
    instance_double(
      Mutant::Subject,
      identification: 'subject',
      context:,
      source:         'original'
    )
  end

  before do
    allow(context).to receive(:root)
      .with(node)
      .and_return(root_node)
  end

  describe '.from_node' do
    def apply
      mutation_class.from_node(subject: mutation_subject, node:)
    end

    before do
      allow(Unparser).to receive(:unparse_validate_ast_either).and_return(result)
    end

    context 'on passing validation' do
      let(:result) { right('nil') }

      it 'validates correct ast' do
        apply

        expect(Unparser)
          .to have_received(:unparse_validate_ast_either)
          .with(ast: Unparser::AST.from_node(node:))
      end

      it 'returns expected mutation' do
        expect(apply).to eql(
          right(
            mutation_class.new(
              subject: mutation_subject,
              node:    s(:nil),
              source:  'nil'
            )
          )
        )
      end
    end

    context 'on failing validation' do
      let(:result) { left(unparser_validation) }

      let(:unparser_validation) { instance_double(Unparser::Validation) }

      it 'validates correct ast' do
        apply

        expect(Unparser)
          .to have_received(:unparse_validate_ast_either)
          .with(ast: Unparser::AST.from_node(node:))
      end

      it 'returns expected mutation' do
        expect(apply).to eql(
          left(
            described_class::GenerationError.new(
              node:,
              subject:             mutation_subject,
              unparser_validation:
            )
          )
        )
      end
    end
  end

  describe '#subject' do
    subject { object.subject }

    it { is_expected.to be(subject) }
  end

  describe '#node' do
    subject { object.node }

    it { is_expected.to be(node) }
  end

  describe '#insert' do
    subject { object }

    def apply
      subject.insert(kernel)
    end

    before do
      allow(mutation_subject).to receive(:prepare)
        .and_return(mutation_subject)

      allow(mutation_subject).to receive(:post_insert)
        .and_return(mutation_subject)

      allow(Mutant::Loader).to receive(:call)
        .and_return(loader_result)
    end

    let(:expected_source) { '1' }

    context 'on successful loader result' do
      let(:loader_result) { Mutant::Loader::SUCCESS }

      it 'performs insertion with cleanup' do
        apply

        expect(mutation_subject).to have_received(:prepare).ordered

        expect(Mutant::Loader).to have_received(:call)
          .ordered
          .with(
            binding: TOPLEVEL_BINDING,
            kernel:,
            source:  expected_source,
            subject: mutation_subject
          )

        expect(mutation_subject).to have_received(:post_insert).ordered
      end

      it 'returns loader result' do
        expect(apply).to eql(loader_result)
      end
    end

    # Undefining `initialize` warns, which is not a warning of the mutation
    context 'when preparing the subject warns' do
      let(:loader_result) { Mutant::Loader::SUCCESS }

      around do |example|
        verbose  = $VERBOSE
        $VERBOSE = true
        example.run
      ensure
        $VERBOSE = verbose
      end

      it 'silences these warnings, and none of the insertion' do
        verbose = []

        allow(mutation_subject).to receive(:prepare) { verbose << $VERBOSE }

        allow(Mutant::Loader).to receive(:call) do
          verbose << $VERBOSE
          loader_result
        end

        apply

        expect(verbose).to eql([nil, true])
      end

      it 'restores the warnings when the subject raises' do
        allow(mutation_subject).to receive(:prepare).and_raise(NameError)

        expect { apply }.to raise_error(NameError)
        expect($VERBOSE).to be(true)
      end
    end

    context 'on failed loader result' do
      let(:loader_result) { Mutant::Loader::VOID_VALUE }

      it 'does perform insertion without cleanup' do
        apply

        expect(mutation_subject).to have_received(:prepare).ordered

        expect(Mutant::Loader).to have_received(:call)
          .ordered
          .with(
            binding: TOPLEVEL_BINDING,
            kernel:,
            source:  expected_source,
            subject: mutation_subject
          )

        expect(mutation_subject).to_not have_received(:post_insert)
      end

      it 'returns loader result' do
        expect(apply).to eql(loader_result)
      end
    end
  end

  describe '#code' do
    subject { object.code }

    it { is_expected.to eql('8771a') }

    it_behaves_like 'an idempotent method'
  end

  describe '#original_source' do
    subject { object.original_source }

    it { is_expected.to eql('original') }

    it_behaves_like 'an idempotent method'
  end

  describe '#source' do
    subject { object.source }

    it { is_expected.to eql('nil') }

    it_behaves_like 'an idempotent method'
  end

  describe '#diff' do
    def apply
      object.diff
    end

    it 'returns expected diff' do
      expect(apply).to eql(
        Unparser::Diff.new(%w[original], %w[nil])
      )
    end
  end

  describe '#identification' do

    subject { object.identification }

    it { is_expected.to eql('test:subject:8771a') }

    it_behaves_like 'an idempotent method'
  end

  describe '#evil?' do
    {
      Mutant::Mutation::Evil    => true,
      Mutant::Mutation::Neutral => false,
      Mutant::Mutation::Noop    => false
    }.each do |mutation_class, expected|
      it "returns #{expected} on #{mutation_class}" do
        mutation = mutation_class.from_node(subject: mutation_subject, node: s(:nil)).from_right

        expect(mutation.evil?).to be(expected)
      end
    end
  end
end
