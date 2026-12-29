# frozen_string_literal: true

RSpec.describe Mutant::Verification do
  setup_shared_context

  let(:neutral) { Mutant::Mutation::Neutral.from_node(subject: subject_a, node: subject_a_node).from_right }

  describe '.call' do
    let(:env) do
      Mutant::Env.empty(world, config).with(
        mutations: [neutral, mutation_a, mutation_b],
        subjects:  [subject_a]
      )
    end

    let(:verification_env) do
      env.with(
        config:    config.with(
          coverage_criteria: Mutant::Config::CoverageCriteria.new(
            process_abort: false,
            test_result:   true,
            timeout:       false,
            warning:       true
          )
        ),
        mutations: [neutral]
      )
    end

    let(:config) do
      super().with(
        coverage_criteria: Mutant::Config::CoverageCriteria::DEFAULT.with(
          process_abort: true,
          test_result:   false,
          warning:       true
        ),
        jobs:              3,
        reporter:
      )
    end

    let(:driver)        { instance_double(Mutant::Parallel::Driver, stop: nil)             }
    let(:events)        { []                                                               }
    let(:reporter)      { instance_double(Mutant::Reporter, delay: 0.5)                    }
    let(:result)        { instance_double(described_class::Result)                         }
    let(:status_active) { instance_double(Mutant::Parallel::Status, done?: false)          }
    let(:status_done)   { instance_double(Mutant::Parallel::Status, done?: true, payload: result) }

    def apply = described_class.call(env)

    # Methods are only equal when their receivers are identical
    def describe_config(config)
      config.with(
        block:            [config.block.receiver, config.block.name],
        on_process_start: [config.on_process_start.receiver, config.on_process_start.name]
      )
    end

    before do
      %i[verification_start verification_progress verification_report].each do |name|
        allow(reporter).to receive(name) { |object| events << [name, object] }
      end

      allow(world).to receive(:record) do |name, &block|
        events << [:record, name]
        block.call
      end

      allow(driver).to receive(:wait_timeout).with(0.5).and_return(status_active, status_done)

      allow(Mutant::Parallel).to receive(:async) do |**attributes|
        events << [:async, attributes.transform_values { |value| value.equal?(world) ? value : describe_config(value) }]
        driver
      end

      allow(Signal).to receive(:trap) do |signal, &block|
        events << [:trap, signal]
        block.call
      end
    end

    it 'returns the result' do
      expect(apply).to eql(right(result))
    end

    it 'only runs the original code, and only accepts passing tests' do
      apply

      expect(events).to eql(
        [
          [:verification_start, verification_env],
          %i[record verification],
          [
            :async,
            {
              config: Mutant::Parallel::Config.new(
                block:            [verification_env, :cover_index],
                capture_output:   true,
                jobs:             3,
                on_process_start: [verification_env, :emit_mutation_worker_process_start],
                process_name:     'mutant-verification-process',
                sink:             described_class::Sink.new(env: verification_env),
                source:           Mutant::Parallel::Source::Array.new(jobs: [0]),
                thread_name:      'mutant-verification-thread',
                timeout:          nil
              ),
              world:
            }
          ],
          [:trap, 'INT'],
          [:verification_progress, status_active],
          %i[record report],
          [:verification_report, result]
        ]
      )
    end

    context 'when debugging the worker' do
      let(:config) { super().with(debug_worker: true) }

      it 'does not capture the output' do
        apply

        expect(events.assoc(:async).last.fetch(:config).capture_output).to be(false)
      end
    end

    it 'stops the driver on interrupt' do
      apply

      expect(driver).to have_received(:stop)
    end
  end
end

RSpec.describe Mutant::Verification::Sink do
  setup_shared_context

  let(:object) { described_class.new(env:) }

  let(:response) do
    Mutant::Parallel::Response.new(
      error:  nil,
      job:    0,
      log:    Mutant::LogCapture::String.new(content: ''),
      result: mutation_a_index_result
    )
  end

  describe '#response' do

    before { allow(Mutant::Result::JSONWriter).to receive(:new) }

    context 'when the tests fail to give the expected result' do
      with(:mutation_a_test_result) { { passed: true } }

      it 'does not write a session' do
        expect(object.response(response)).to be(object)
        expect(Mutant::Result::JSONWriter).to_not have_received(:new)
      end
    end
  end

  describe '#status' do
    it 'returns a verification result' do
      allow(timer).to receive(:now).and_return(1.0, 3.0)
      object.response(response)

      expect(object.status).to eql(
        Mutant::Verification::Result.new(
          env:,
          runtime:         2.0,
          subject_results: [subject_a_result.with(coverage_results: [mutation_a_coverage_result])]
        )
      )
    end
  end
end

RSpec.describe Mutant::Verification::Result do
  setup_shared_context

  let(:object) { described_class.new(env:, runtime: 1.0, subject_results: [subject_a_result]) }

  describe '#amount_mutations' do
    let(:mutations) { [Mutant::Mutation::Neutral.from_node(subject: subject_a, node: subject_a_node).from_right] }

    it 'counts the mutations to run' do
      expect(object.amount_mutations).to be(1)
    end
  end

  describe '#amount_mutation_results' do
    it 'counts the verified subjects' do
      expect(object.amount_mutation_results).to be(1)
    end
  end

  describe '#amount_untested' do
    it 'does not count subjects with tests' do
      expect(object.amount_untested).to be(0)
    end

    context 'when mutant selects no tests' do
      with(:subject_a_result) { { tests: [] } }

      it 'counts the subject' do
        expect(object.amount_untested).to be(1)
      end
    end
  end

  describe '#success?' do
    it 'is true when all subjects pass' do
      expect(object.success?).to be(true)
    end

    context 'when a subject fails' do
      with(:mutation_a_criteria_result) { { test_result: false } }

      it 'is false' do
        expect(object.success?).to be(false)
      end
    end

    context 'when mutant skipped a subject' do
      before { allow(env).to receive_messages(skipped_subjects: [subject_a]) }

      it 'is false' do
        expect(object.success?).to be(false)
      end
    end
  end
end
