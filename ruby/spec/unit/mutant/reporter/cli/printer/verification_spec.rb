# frozen_string_literal: true

RSpec.describe Mutant::Reporter::CLI::Printer::Verification do
  setup_shared_context

  let(:mutation_a) { Mutant::Mutation::Neutral.from_node(subject: subject_a, node: subject_a_node).from_right }
  let(:mutations)  { [mutation_a] }

  let(:result) do
    Mutant::Verification::Result.new(env:, runtime: 4.0, subject_results: [subject_a_result])
  end

  let(:reportable) { result }

  with(:subject_a_result) { { coverage_results: [mutation_a_coverage_result] } }

  describe described_class::Env do
    let(:reportable) { env }

    it_reports <<~'REPORT'
      Verification environment:
      Usage:           unknown
      Matcher:         #<Mutant::Matcher::Config empty>
      Integration:     null
      Jobs:            auto
      Includes:        []
      Requires:        []
      Operators:       light
      MutationTimeout: 5
      Subjects:        1
    REPORT
  end

  describe described_class::Result do
    context 'when all subjects pass' do
      it_reports <<~'REPORT'
        Subjects:        1
        Verified:        1
        Failed:          0
        Skipped:         0
        Untested:        0
        Runtime:         4.00s
        Killtime:        1.00s
      REPORT
    end

    context 'when a subject fails' do
      with(:mutation_a_criteria_result) { { test_result: false } }

      it 'reports the subject in full' do
        described_class.call(output:, object: reportable)

        expect(output.string).to eql(<<~REPORT)
          The tests of these subjects do not pass on the original code:
          subject-a
          tests: 1, runtime: 1.00s, killtime: 1.00s
          #{mutation_a.identification}
          -----------------------
          --- Neutral failure ---
          Original code was inserted unmutated. And the test did NOT PASS.
          Your tests do not pass initially or you found a bug in mutant / unparser.
          Subject AST:
          s(:true)
          Unparsed Source:
          true
          -----------------------
          selected tests (1):
          - test-a
          Subjects:        1
          Verified:        1
          Failed:          1
          Skipped:         0
          Untested:        0
          Runtime:         4.00s
          Killtime:        1.00s
        REPORT
      end
    end

    context 'when mutant skipped a subject' do
      before { allow(env).to receive_messages(skipped_subjects: [subject_a]) }

      it_reports <<~'REPORT'
        Mutant failed to generate the mutations of these subjects:
        subject-a
        Subjects:        1
        Verified:        1
        Failed:          0
        Skipped:         1
        Untested:        0
        Runtime:         4.00s
        Killtime:        1.00s
      REPORT
    end
  end

  describe described_class::StatusProgressive::Pipe,
           mutant_expression: 'Mutant::Reporter::CLI::Printer::StatusProgressive::Pipe' do
    let(:reportable) { status.with(payload: result) }

    it_reports "progress: 01/01 failed: 0 runtime: 4.00s killtime: 1.00s subjects/s: 0.25\n"
  end

  describe described_class::StatusProgressive::Tty,
           mutant_expression: 'Mutant::Reporter::CLI::Printer::StatusProgressive::Tty' do
    let(:reportable) { status.with(payload: result) }

    let(:output) do
      Mutant::Reporter::CLI::Format::Output.new(tty: true, buffer: StringIO.new, terminal_width: 60)
    end

    it 'writes a progress bar' do
      described_class.call(output:, object: reportable)

      expect(output.buffer.string).to eql(
        Unparser::Color::GREEN.format('VERIFYING 1/1 (100.0%) ███████████████ failed: 0 4.0s 0.25/s')
      )
    end
  end
end
