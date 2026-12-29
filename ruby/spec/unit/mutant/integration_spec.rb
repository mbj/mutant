# frozen_string_literal: true

RSpec.describe Mutant::Integration do
  let(:object) do
    Class.new(described_class).new(
      arguments:         [],
      expression_parser:,
      world:
    )
  end

  let(:expression_parser) { instance_double(Mutant::Expression::Parser) }
  let(:world)             { fake_world                                  }

  describe '#setup' do
    def apply
      object.setup
    end

    it 'returns self' do
      expect(apply).to be(object)
    end
  end

  describe '.setup' do
    def apply
      described_class.setup(env)
    end

    let(:integration)      { instance_double(Mutant::Integration::Null) }
    let(:integration_name) { 'null'                                     }

    let(:config) do
      instance_double(
        Mutant::Config,
        integration:       Mutant::Integration::Config::DEFAULT.with(name: integration_name),
        expression_parser:
      )
    end

    let(:env) do
      instance_double(
        Mutant::Env,
        config:,
        world:
      )
    end

    before do
      allow(world.kernel).to receive_messages(require: undefined)
      allow(described_class).to receive_messages(const_get: described_class::Null)
      allow(described_class::Null).to receive_messages(new: integration)
      allow(integration).to receive_messages(setup: integration)
    end

    context 'when integration is not configured' do
      let(:integration_name) { nil }

      it 'returns error' do
        expect(apply).to eql(Mutant::Either::Left.new(<<~MESSAGE))
          No test framework integration configured.
          See https://github.com/mbj/mutant/blob/master/docs/configuration.md#integration
        MESSAGE
      end
    end

    context 'when require fails' do
      let(:exception) { LoadError.new('some-load-error') }

      before do
        allow(world.kernel).to receive(:require).and_raise(exception)
      end

      it 'returns error' do
        expect(apply).to eql(Mutant::Either::Left.new(<<~MESSAGE))
          Unable to load integration mutant-null:
          #{exception.inspect}
          You may have to install the gem mutant-null!
        MESSAGE
      end
    end

    context 'when constant lookup fails' do
      let(:exception) { NameError.new('some-name-error') }

      before do
        allow(described_class).to receive(:const_get).and_raise(exception)
      end

      it 'returns error' do
        expect(apply).to eql(Mutant::Either::Left.new(<<~MESSAGE))
          Unable to load integration mutant-null:
          #{exception.inspect}
          This is a bug in the integration you have to report.
          The integration is supposed to define Mutant::Integration::Null!
        MESSAGE
      end
    end

    context 'when the integration finds no test files' do
      before do
        allow(integration).to receive(:setup).and_raise(described_class::TestFiles::Error, 'some-message')
      end

      it 'returns error' do
        expect(apply).to eql(Mutant::Either::Left.new('some-message'))
      end
    end

    context 'when integration name contains hyphens' do
      let(:integration_name) { 'some-integration' }

      it 'performs actions in expected sequence' do
        apply

        expect(world.kernel)
          .to have_received(:require)
          .with('mutant/integration/some-integration')
          .ordered

        expect(described_class)
          .to have_received(:const_get)
          .with('SomeIntegration')
          .ordered
      end
    end

    context 'when integration name contains underscores' do
      let(:integration_name) { 'some_integration' }

      it 'performs actions in expected sequence' do
        apply

        expect(world.kernel)
          .to have_received(:require)
          .with('mutant/integration/some_integration')
          .ordered

        expect(described_class)
          .to have_received(:const_get)
          .with('SomeIntegration')
          .ordered
      end
    end

    it 'performs actions in expected sequence' do
      apply

      expect(world.kernel)
        .to have_received(:require)
        .with('mutant/integration/null')
        .ordered

      expect(described_class)
        .to have_received(:const_get)
        .with('Null')
        .ordered

      expect(described_class::Null)
        .to have_received(:new)
        .with(object.to_h)
        .ordered

      expect(integration)
        .to have_received(:setup)
        .ordered
    end

    it 'returns integration instance' do
      expect(apply).to eql(
        Mutant::Either::Right.new(integration)
      )
    end
  end
end

RSpec.describe Mutant::Integration::Null do
  let(:object) do
    described_class.new(
      arguments:         %w[argument-a argument-b],
      expression_parser:,
      world:
    )
  end

  let(:expression_parser) { instance_double(Mutant::Expression::Parser) }
  let(:world)             { fake_world                                  }

  describe '#available_tests' do
    it 'returns no tests' do
      expect(object.available_tests).to eql([])
    end
  end

  describe '#all_tests' do
    subject { object.all_tests }

    it { is_expected.to eql([]) }

    it_behaves_like 'an idempotent method'
  end

  describe '#call' do
    let(:tests) { instance_double(Array) }

    subject { object.call(tests) }

    it 'returns test result' do
      is_expected.to eql(
        Mutant::Result::Test.new(
          job_index: nil,
          output:    Mutant::LogCapture::String.new(content: ''),
          passed:    true,
          runtime:   0.0
        )
      )
    end
  end
end
