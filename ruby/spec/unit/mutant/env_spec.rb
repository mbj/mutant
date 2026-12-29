# frozen_string_literal: true

RSpec.describe Mutant::Env do
  subject do
    described_class.new(
      config:,
      hooks:,
      integration:,
      matchable_scopes: [],
      mutations:        [mutation],
      parser:           Mutant::Parser.new,
      selector:,
      skipped_subjects: [],
      subjects:,
      world:
    )
  end

  let(:coverage_criteria) { Mutant::Config::CoverageCriteria::DEFAULT }
  let(:hooks)             { instance_double(Mutant::Hooks)       }
  let(:integration_name)  { instance_double(String)              }
  let(:isolation)         { Mutant::Isolation::None.new          }
  let(:process_status)    { nil                                  }
  let(:reporter)          { instance_double(Mutant::Reporter)    }
  let(:selector)          { instance_double(Mutant::Selector)    }
  let(:subject_a)         { instance_double(Mutant::Subject, :a) }
  let(:subject_b)         { instance_double(Mutant::Subject, :b) }
  let(:subjects)          { [subject_a, subject_b]               }
  let(:test_a)            { instance_double(Mutant::Test, :a)    }
  let(:test_b)            { instance_double(Mutant::Test, :b)    }
  let(:test_c)            { instance_double(Mutant::Test, :c)    }
  let(:world)             { fake_world                           }

  let(:integration) do
    instance_double(Mutant::Integration, all_tests: [test_a, test_b, test_c])
  end

  let(:mutation) do
    instance_double(
      Mutant::Mutation,
      subject: subject_a
    )
  end

  let(:mutation_config) do
    Mutant::Mutation::Config::DEFAULT.with(timeout: 1.0)
  end

  let(:config) do
    instance_double(
      Mutant::Config,
      coverage_criteria:,
      expression_parser: instance_double(Mutant::Expression::Parser),
      integration:       Mutant::Integration::Config::DEFAULT.with(name: integration_name),
      isolation:,
      mutation:          mutation_config,
      reporter:
    )
  end

  before do
    allow(selector).to receive(:call)
      .with(subject_a)
      .and_return([test_a, test_b])

    allow(selector).to receive(:call)
      .with(subject_b)
      .and_return([test_b, test_c])

    allow(world.timer).to receive(:now).and_return(2.0, 3.0)
  end

  def isolation_success(value)
    Mutant::Isolation::Result.new(
      log:            Mutant::LogCapture::String.new(content: ''),
      exception:      nil,
      process_status:,
      timeout:        nil,
      value:
    )
  end

  describe '#run_test_index' do
    def apply
      subject.run_test_index(test_index)
    end

    let(:test_index) { 0 }

    let(:test_result) do
      Mutant::Result::Test.new(
        job_index: nil,
        output:    Mutant::LogCapture::String.new(content: ''),
        passed:    true,
        runtime:   0.1
      )
    end

    let(:raw_expectations) do
      [
        {
          receiver:  integration,
          selector:  :call,
          arguments: [[test_a]],
          reaction:  { return: test_result }
        }
      ]
    end

    it 'returns env result' do
      verify_events { expect(apply).to eql(test_result) }
    end
  end

  describe '#cover_index' do
    let(:mutation_index) { 0 }

    def apply
      subject.cover_index(mutation_index)
    end

    before do
      allow(isolation).to receive(:call) do |&block|
        isolation_success(block.call)
      end

      allow(mutation).to receive_messages(insert: loader_result)

      allow(hooks).to receive_messages(run: undefined)
    end

    shared_examples 'mutation kill' do
      it 'returns expected result' do
        expect(apply).to eql(
          Mutant::Result::MutationIndex.new(
            isolation_result:,
            mutation_index:,
            runtime:          1.0
          )
        )
      end
    end

    context 'when loader is successful' do
      let(:isolation_result) { isolation_success(test_result)        }
      let(:loader_result)    { Mutant::Either::Right.new(nil)        }
      let(:test_result)      { instance_double(Mutant::Result::Test) }

      before do
        allow(integration).to receive_messages(call: test_result)
      end

      it 'performs IO in expected sequence' do
        apply

        expect(isolation).to have_received(:call).ordered.with(config.mutation.timeout)
        expect(hooks).to have_received(:run).ordered.with(:mutation_insert_pre, mutation:)
        expect(mutation).to have_received(:insert).ordered.with(world.kernel)
        expect(hooks).to have_received(:run).ordered.with(:mutation_insert_post, mutation:)
        expect(integration).to have_received(:call).ordered.with([test_a, test_b])
      end

      include_examples 'mutation kill'

      it 'does not record warnings' do
        allow(Mutant::WarningRecorder).to receive(:new)

        apply

        expect(Mutant::WarningRecorder).not_to have_received(:new)
      end
    end

    context 'when warnings fail tests' do
      let(:coverage_criteria) { super().with(warning: true)         }
      let(:isolation_result)  { isolation_success(expected_result)  }
      let(:loader_result)     { Mutant::Either::Right.new(nil)      }
      let(:messages)          { []                                  }

      let(:recorder) { instance_double(Mutant::WarningRecorder, messages:) }

      let(:test_result) do
        Mutant::Result::Test.new(
          job_index: nil,
          output:    Mutant::LogCapture::String.new(content: 'output'),
          passed:    true,
          runtime:   0.1
        )
      end

      before do
        allow(Mutant::WarningRecorder).to receive(:new).and_return(recorder)
        allow(recorder).to receive_messages(install: recorder)
        allow(world.stderr).to receive(:puts)
        allow(integration).to receive_messages(call: test_result)
      end

      context 'without any warnings' do
        let(:expected_result) { test_result }

        include_examples 'mutation kill'

        it 'records warnings from the insertion on' do
          events = []

          allow(hooks).to receive(:run) { |name, **| events << name }
          allow(recorder).to receive(:install) { events << :install; recorder }
          allow(mutation).to receive(:insert) { events << :insert; loader_result }

          apply

          expect(Mutant::WarningRecorder).to have_received(:new).with(stderr: world.stderr, warning: Warning)
          expect(events).to eql(%i[mutation_insert_pre install insert mutation_insert_post])
        end

        it 'does not print anything' do
          apply

          expect(world.stderr).not_to have_received(:puts)
        end

        context 'when the loader is not successful' do
          let(:expected_result) { Mutant::Result::Test::VoidValue.instance }
          let(:loader_result)   { Mutant::Either::Left.new(nil)            }

          include_examples 'mutation kill'
        end
      end

      context 'with a warning of the tests' do
        let(:expected_result) { test_result.with(passed: false) }

        before do
          allow(integration).to receive(:call) do
            messages << "warning\n"
            test_result
          end
        end

        include_examples 'mutation kill'

        it 'prints the reason' do
          apply

          expect(world.stderr).to have_received(:puts).with(<<~'MESSAGE')
            Ruby warnings fail the tests, as `coverage_criteria.warning` is enabled:
            warning
          MESSAGE
        end
      end

      context 'with a warning of the insertion' do
        let(:expected_result) do
          Mutant::Result::Test.new(
            job_index: nil,
            output:    Mutant::LogCapture::String.new(content: ''),
            passed:    false,
            runtime:   0.0
          )
        end

        before do
          allow(mutation).to receive(:insert) do
            messages.push("warning a\n", "warning b\n")
            loader_result
          end
        end

        include_examples 'mutation kill'

        it 'does not run the tests, and prints the reason' do
          apply

          expect(integration).not_to have_received(:call)
          expect(world.stderr).to have_received(:puts).once.with(<<~'MESSAGE')
            Ruby warnings fail the tests, as `coverage_criteria.warning` is enabled:
            warning a
            warning b
          MESSAGE
        end
      end
    end

    context 'when loader is not successful' do
      let(:loader_result) { Mutant::Either::Left.new(nil) }

      let(:isolation_result) do
        isolation_success(Mutant::Result::Test::VoidValue.instance)
      end

      it 'performs IO in expected sequence' do
        apply

        expect(isolation).to have_received(:call).ordered
        expect(mutation).to have_received(:insert).ordered.with(world.kernel)
      end

      include_examples 'mutation kill'
    end
  end

  describe '#cover_index without selected tests' do
    before do
      allow(selector).to receive(:call).with(subject_a).and_return([])
      allow(isolation).to receive(:call)
    end

    def apply
      subject.cover_index(0)
    end

    it 'returns the result of passing tests' do
      expect(apply).to eql(
        Mutant::Result::MutationIndex.new(
          isolation_result: isolation_success(
            Mutant::Result::Test.new(
              job_index: nil,
              output:    Mutant::LogCapture::String.new(content: ''),
              passed:    true,
              runtime:   0.0
            )
          ),
          mutation_index:   0,
          runtime:          1.0
        )
      )
    end

    it 'does not run the mutation' do
      apply

      expect(isolation).not_to have_received(:call)
    end
  end

  describe '#emit_mutation_worker_process_start' do
    let(:index) { 0 }

    def apply
      subject.emit_mutation_worker_process_start(index:)
    end

    before do
      allow(hooks).to receive_messages(run: undefined)
    end

    it 'dispatches expected hook' do
      apply

      expect(hooks).to have_received(:run).with(:mutation_worker_process_start, index:)
    end
  end

  describe '#emit_test_worker_process_start' do
    let(:index) { 0 }

    def apply
      subject.emit_test_worker_process_start(index:)
    end

    before do
      allow(hooks).to receive_messages(run: undefined)
    end

    it 'dispatches expected hook' do
      apply

      expect(hooks).to have_received(:run).with(:test_worker_process_start, index:)
    end
  end

  describe '#selections' do
    def apply
      subject.selections
    end

    it 'returns expected selections' do
      expect(apply).to eql(
        subject_a => [test_a, test_b],
        subject_b => [test_b, test_c]
      )
    end
  end

  describe '#warn' do
    def apply
      subject.warn(message)
    end

    before do
      allow(reporter).to receive_messages(warn: reporter)
    end

    let(:message) { 'test-warning' }

    it 'warns via the reporter' do
      apply

      expect(reporter).to have_received(:warn).with(message)
    end

    it 'returns self' do
      expect(apply).to be(subject)
    end
  end

  describe '#amount_mutations' do
    def apply
      subject.amount_mutations
    end

    context 'on an evil mutation' do
      before do
        allow(mutation).to receive(:evil?).and_return(true)
      end

      it 'counts the mutation' do
        expect(apply).to be(1)
      end
    end

    context 'on a neutral mutation' do
      before do
        allow(mutation).to receive(:evil?).and_return(false)
      end

      it 'does not count the mutation' do
        expect(apply).to be(0)
      end
    end
  end

  describe '#amount_all_tests' do
    def apply
      subject.amount_all_tests
    end

    it 'returns expected value' do
      expect(apply).to be(3)
    end
  end

  describe '#amount_available_tests' do
    def apply
      subject.amount_available_tests
    end

    before do
      allow(integration).to receive(:available_tests).and_return([test_a, test_b])
    end

    it 'returns expected value' do
      expect(apply).to be(2)
    end
  end

  describe '#test_subject_ratio' do
    def apply
      subject.test_subject_ratio
    end

    context 'on empty subjects' do
      let(:subjects) { [] }

      it 'returns expected value' do
        expect(apply).to eql(Rational(0))
      end
    end

    context 'on non empty subjects' do
      it 'returns expected value' do
        expect(apply).to eql(Rational(3, 2))
      end
    end
  end

  describe '.empty' do
    def apply
      described_class.empty(world, config)
    end

    it 'returns empty env' do
      integration = Mutant::Integration::Null.new(
        arguments:         Mutant::EMPTY_ARRAY,
        expression_parser: config.expression_parser,
        world:
      )

      expect(apply).to eql(
        described_class.new(
          config:,
          hooks:            Mutant::Hooks.empty,
          integration:,
          matchable_scopes: Mutant::EMPTY_ARRAY,
          mutations:        Mutant::EMPTY_ARRAY,
          parser:           Mutant::Parser.new,
          selector:         Mutant::Selector::Null.new,
          skipped_subjects: Mutant::EMPTY_ARRAY,
          subjects:         Mutant::EMPTY_ARRAY,
          world:
        )
      )
    end
  end

  describe '#record' do
    before do
      allow(subject.world.recorder).to receive(:record) do |name, &block|
        events << [name, block.call]
      end
    end

    let(:block)  { -> { :value } }
    let(:events) { [] }

    def apply
      subject.record(:test_segment, &block)
    end

    it 'forwards calls to configured segment recorder' do
      apply

      expect(events).to eql([%i[test_segment value]])
    end
  end
end
