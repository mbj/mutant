# frozen_string_literal: true

RSpec.describe Mutant::Reporter::CLI::Printer::EnvResult do
  setup_shared_context

  let(:reportable) { env_result }

  context 'when mutant skipped subjects' do
    before { allow(env).to receive_messages(skipped_subjects: [subject_a]) }

    it 'lists them after the results' do
      described_class.call(output:, object: reportable)

      expect(output.string).to end_with(<<~'STR')
        Coverage:        100.00%
        Mutant failed to generate the mutations of these subjects:
        subject-a
      STR
    end
  end

  context 'with a pending subject' do
    with(:subject_a_result) { { exactly_pending: true, pending: true } }

    context 'when all mutations are killed' do
      describe '.call' do
        it_reports <<~'STR'
          Fully covered pending subjects detected, exiting nonzero!
          The tests kill all mutations of these subjects. Remove them from the pending
          subjects, so that mutant fails when a mutation is alive again.
          subject-a
          Mutant environment:
          Usage:           unknown
          Matcher:         #<Mutant::Matcher::Config empty>
          Integration:     null
          Jobs:            auto
          Includes:        []
          Requires:        []
          Operators:       light
          MutationTimeout: 5
          Selection:       null
          Subjects:        1
          All-Tests:       2
          Available-Tests: 1
          Selected-Tests:  1
          Tests/Subject:   1.00 avg
          Mutations:       2
          Results:         2
          Kills:           2
          Alive:           0
          Timeouts:        0
          Runtime:         4.00s
          Killtime:        2.00s
          Efficiency:      50.00%
          Mutations/s:     0.50
          Coverage:        100.00%
        STR
      end
    end

    context 'when a mutation is alive' do
      with(:mutation_a_criteria_result) { { test_result: false } }

      describe '.call' do
        it_reports <<~'STR'
          Mutant environment:
          Usage:           unknown
          Matcher:         #<Mutant::Matcher::Config empty>
          Integration:     null
          Jobs:            auto
          Includes:        []
          Requires:        []
          Operators:       light
          MutationTimeout: 5
          Selection:       null
          Subjects:        1
          All-Tests:       2
          Available-Tests: 1
          Selected-Tests:  1
          Tests/Subject:   1.00 avg
          Mutations:       2
          Pending:         1
          Results:         2
          Kills:           1
          Alive:           0
          Timeouts:        0
          Runtime:         4.00s
          Killtime:        2.00s
          Efficiency:      50.00%
          Mutations/s:     0.50
          Coverage:        100.00%
        STR
      end
    end
  end

  context 'with alive mutations' do
    with(:mutation_a_criteria_result) { { test_result: false } }

    describe '.call' do
      it_reports <<~'STR'
        Uncovered mutations detected, exiting nonzero!
        Alive mutations require one of two actions:
        A) Keep the mutated code: Your tests specify the correct semantics,
           and the original code is redundant. Accept the mutation.
        B) Add a missing test: The original code is correct, but the tests
           do not verify the behavior the mutation removed.
        For what each mutation asks and how to respond, see:
        https://github.com/mbj/mutant/blob/main/docs/mutations.md
        subject-a
        tests: 1, runtime: 2.00s, killtime: 2.00s
        evil:subject-a:d27d2
        -----------------------
        @@ -1 +1 @@
        -true
        +false
        -----------------------
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         2
        Kills:           1
        Alive:           1
        Timeouts:        0
        Runtime:         4.00s
        Killtime:        2.00s
        Efficiency:      50.00%
        Mutations/s:     0.50
        Coverage:        50.00%
      STR
    end
  end

  context 'with alive mutations on tty' do
    with(:mutation_a_criteria_result) { { test_result: false } }

    before do
      allow(output).to receive(:tty?).and_return(true)
    end

    describe '.call' do
      it_reports(
        [
          [Unparser::Color::NONE,  Mutant::Reporter::CLI::Printer::AliveResults::ALIVE_EXPLANATION],
          [Unparser::Color::RED,   'subject-a'],
          [Unparser::Color::NONE,
           "\ntests: 1, runtime: 2.00s, killtime: 2.00s\nevil:subject-a:d27d2\n-----------------------\n"],
          [Unparser::Color::NONE,  "@@ -1 +1 @@\n"],
          [Unparser::Color::RED,   "-true\n"],
          [Unparser::Color::GREEN, "+false\n"],
          [Unparser::Color::NONE,  "-----------------------\nMutant environment:\n"],
          [Unparser::Color::NONE,  "Usage:           unknown\n"],
          [Unparser::Color::NONE,  "Matcher:         #<Mutant::Matcher::Config empty>\n"],
          [Unparser::Color::NONE,  "Integration:     null\n"],
          [Unparser::Color::NONE,  "Jobs:            auto\n"],
          [Unparser::Color::NONE,  "Includes:        []\n"],
          [Unparser::Color::NONE,  "Requires:        []\n"],
          [Unparser::Color::NONE,  "Operators:       light\n"],
          [Unparser::Color::NONE,  "MutationTimeout: 5\n"],
          [Unparser::Color::NONE,  "Selection:       null\n"],
          [Unparser::Color::NONE,  "Subjects:        1\n"],
          [Unparser::Color::NONE,  "All-Tests:       2\n"],
          [Unparser::Color::NONE,  "Available-Tests: 1\n"],
          [Unparser::Color::NONE,  "Selected-Tests:  1\n"],
          [Unparser::Color::NONE,  "Tests/Subject:   1.00 avg\n"],
          [Unparser::Color::NONE,  "Mutations:       2\n"],
          [Unparser::Color::NONE,  "Results:         2\n"],
          [Unparser::Color::NONE,  "Kills:           1\n"],
          [Unparser::Color::NONE,  "Alive:           1\n"],
          [Unparser::Color::NONE,  "Timeouts:        0\n"],
          [Unparser::Color::NONE,  "Runtime:         4.00s\n"],
          [Unparser::Color::NONE,  "Killtime:        2.00s\n"],
          [Unparser::Color::NONE,  "Efficiency:      50.00%\n"],
          [Unparser::Color::NONE,  "Mutations/s:     0.50\n"],
          [Unparser::Color::RED,   'Coverage:        50.00%'],
          [Unparser::Color::NONE,  "\n"]
        ].map { |color, text| color.format(text) }.join
      )
    end
  end

  context 'with two alive evil mutations' do
    with(:mutation_a_criteria_result) { { test_result: false } }
    with(:mutation_b_criteria_result) { { test_result: false } }

    describe '.call' do
      it_reports <<~'STR'
        Uncovered mutations detected, exiting nonzero!
        Alive mutations require one of two actions:
        A) Keep the mutated code: Your tests specify the correct semantics,
           and the original code is redundant. Accept the mutation.
        B) Add a missing test: The original code is correct, but the tests
           do not verify the behavior the mutation removed.
        For what each mutation asks and how to respond, see:
        https://github.com/mbj/mutant/blob/main/docs/mutations.md
        subject-a
        tests: 1, runtime: 2.00s, killtime: 2.00s
        evil:subject-a:d27d2
        -----------------------
        @@ -1 +1 @@
        -true
        +false
        -----------------------
        (1 more alive mutation(s), use `mutant session subject SubjectA#method-a` to see all details)
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         2
        Kills:           0
        Alive:           2
        Timeouts:        0
        Runtime:         4.00s
        Killtime:        2.00s
        Efficiency:      50.00%
        Mutations/s:     0.50
        Coverage:        0.00%
      STR
    end
  end

  context 'with alive mutation without diff' do
    with(:mutation_a_criteria_result) { { test_result: false } }
    with(:mutation_a_result)          { { mutation_diff: nil } }

    describe '.call' do
      it_reports <<~'STR'
        Uncovered mutations detected, exiting nonzero!
        Alive mutations require one of two actions:
        A) Keep the mutated code: Your tests specify the correct semantics,
           and the original code is redundant. Accept the mutation.
        B) Add a missing test: The original code is correct, but the tests
           do not verify the behavior the mutation removed.
        For what each mutation asks and how to respond, see:
        https://github.com/mbj/mutant/blob/main/docs/mutations.md
        subject-a
        tests: 1, runtime: 2.00s, killtime: 2.00s
        evil:subject-a:d27d2
        -----------------------
        BUG: No diff generated, please report circumstances to https://github.com/mbj/mutant
        -----------------------
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         2
        Kills:           1
        Alive:           1
        Timeouts:        0
        Runtime:         4.00s
        Killtime:        2.00s
        Efficiency:      50.00%
        Mutations/s:     0.50
        Coverage:        50.00%
      STR
    end
  end

  context 'with noop and evil both alive' do
    with(:mutation_a_criteria_result) { { test_result: false } }
    with(:mutation_a_result)          { { mutation_type: 'noop' } }
    with(:mutation_b_criteria_result) { { test_result: false } }

    describe '.call' do
      it_reports <<~'STR'
        Uncovered mutations detected, exiting nonzero!
        Alive mutations require one of two actions:
        A) Keep the mutated code: Your tests specify the correct semantics,
           and the original code is redundant. Accept the mutation.
        B) Add a missing test: The original code is correct, but the tests
           do not verify the behavior the mutation removed.
        For what each mutation asks and how to respond, see:
        https://github.com/mbj/mutant/blob/main/docs/mutations.md
        subject-a
        tests: 1, runtime: 2.00s, killtime: 2.00s
        evil:subject-a:d27d2
        -----------------------
        ---- Noop failure -----
        No code was inserted. And the test did NOT PASS.
        This is typically a problem of your specs not passing unmutated.
        -----------------------
        evil:subject-a:d5a9d
        -----------------------
        @@ -1 +1 @@
        -true
        +nil
        -----------------------
        selected tests (1):
        - test-a
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         2
        Kills:           0
        Alive:           2
        Timeouts:        0
        Runtime:         4.00s
        Killtime:        2.00s
        Efficiency:      50.00%
        Mutations/s:     0.50
        Coverage:        0.00%
        The tests of these subjects do not pass on the original code. Mutant cannot trust
        the kills of their mutations:
        subject-a
      STR
    end
  end

  context 'with noop failure only' do
    with(:mutation_a_criteria_result) { { test_result: false } }
    with(:mutation_a_result)          { { mutation_type: 'noop' } }

    describe '.call' do
      it_reports <<~'STR'
        Uncovered mutations detected, exiting nonzero!
        Alive mutations require one of two actions:
        A) Keep the mutated code: Your tests specify the correct semantics,
           and the original code is redundant. Accept the mutation.
        B) Add a missing test: The original code is correct, but the tests
           do not verify the behavior the mutation removed.
        For what each mutation asks and how to respond, see:
        https://github.com/mbj/mutant/blob/main/docs/mutations.md
        subject-a
        tests: 1, runtime: 2.00s, killtime: 2.00s
        evil:subject-a:d27d2
        -----------------------
        ---- Noop failure -----
        No code was inserted. And the test did NOT PASS.
        This is typically a problem of your specs not passing unmutated.
        -----------------------
        selected tests (1):
        - test-a
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         2
        Kills:           1
        Alive:           1
        Timeouts:        0
        Runtime:         4.00s
        Killtime:        2.00s
        Efficiency:      50.00%
        Mutations/s:     0.50
        Coverage:        50.00%
        The tests of these subjects do not pass on the original code. Mutant cannot trust
        the kills of their mutations:
        subject-a
      STR
    end
  end

  context 'with timeout on the original code' do
    with(:mutation_a_criteria_result) { { test_result: false } }
    with(:mutation_a_isolation_result) { { timeout: 5.0, value: nil } }
    with(:mutation_a_result) { { mutation_type: 'neutral' } }

    describe '.call' do
      it_reports <<~'STR'
        Uncovered mutations detected, exiting nonzero!
        Alive mutations require one of two actions:
        A) Keep the mutated code: Your tests specify the correct semantics,
           and the original code is redundant. Accept the mutation.
        B) Add a missing test: The original code is correct, but the tests
           do not verify the behavior the mutation removed.
        For what each mutation asks and how to respond, see:
        https://github.com/mbj/mutant/blob/main/docs/mutations.md
        subject-a
        tests: 1, runtime: 2.00s, killtime: 1.00s
        evil:subject-a:d27d2
        -----------------------
        Mutation analysis ran into the configured timeout of 5 seconds.
        --- Neutral failure ---
        Original code was inserted unmutated. And the test did NOT PASS.
        Your tests did not finish in time. Speed them up, or increase the mutation timeout.
        Subject AST:
        s(:true)
        Unparsed Source:
        false
        -----------------------
        selected tests (1):
        - test-a
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         2
        Kills:           1
        Alive:           1
        Timeouts:        1
        Runtime:         4.00s
        Killtime:        1.00s
        Efficiency:      25.00%
        Mutations/s:     0.50
        Coverage:        50.00%
        The tests of these subjects do not pass on the original code. Mutant cannot trust
        the kills of their mutations:
        subject-a (ran into the timeout of 5 seconds)
      STR
    end
  end

  context 'with alive mutations on a subject without selected tests' do
    with(:mutation_a_criteria_result) { { test_result: false } }
    with(:mutation_b_criteria_result) { { test_result: false } }
    with(:subject_a_result)           { { tests: [] } }

    describe '.call' do
      it_reports <<~'STR'
        Subjects without tests detected, exiting nonzero!
        Mutant selected no tests for these subjects, so it did not run their mutations.
        They count as alive. Add tests for the subjects, or check why mutant did not
        select the existing ones:
        https://github.com/mbj/mutant/blob/main/docs/test-selection.md
        subject-a (2 mutations)
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         2
        Kills:           0
        Alive:           2
        Timeouts:        0
        Runtime:         4.00s
        Killtime:        2.00s
        Efficiency:      50.00%
        Mutations/s:     0.50
        Coverage:        0.00%
      STR
    end
  end

  context 'with alive mutations on subjects with and without selected tests' do
    with(:mutation_a_criteria_result) { { test_result: false } }
    with(:env_result) do
      {
        subject_results: [
          subject_a_result.with(identification: 'subject-b', tests: []),
          subject_a_result
        ]
      }
    end

    describe '.call' do
      it_reports <<~'STR'
        Uncovered mutations detected, exiting nonzero!
        Alive mutations require one of two actions:
        A) Keep the mutated code: Your tests specify the correct semantics,
           and the original code is redundant. Accept the mutation.
        B) Add a missing test: The original code is correct, but the tests
           do not verify the behavior the mutation removed.
        For what each mutation asks and how to respond, see:
        https://github.com/mbj/mutant/blob/main/docs/mutations.md
        subject-a
        tests: 1, runtime: 2.00s, killtime: 2.00s
        evil:subject-a:d27d2
        -----------------------
        @@ -1 +1 @@
        -true
        +false
        -----------------------
        Subjects without tests detected, exiting nonzero!
        Mutant selected no tests for these subjects, so it did not run their mutations.
        They count as alive. Add tests for the subjects, or check why mutant did not
        select the existing ones:
        https://github.com/mbj/mutant/blob/main/docs/test-selection.md
        subject-b (1 mutation)
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         4
        Kills:           2
        Alive:           2
        Timeouts:        0
        Runtime:         4.00s
        Killtime:        4.00s
        Efficiency:      100.00%
        Mutations/s:     1.00
        Coverage:        50.00%
      STR
    end
  end

  context 'without alive mutations' do
    describe '.call' do
      it_reports <<~'STR'
        Mutant environment:
        Usage:           unknown
        Matcher:         #<Mutant::Matcher::Config empty>
        Integration:     null
        Jobs:            auto
        Includes:        []
        Requires:        []
        Operators:       light
        MutationTimeout: 5
        Selection:       null
        Subjects:        1
        All-Tests:       2
        Available-Tests: 1
        Selected-Tests:  1
        Tests/Subject:   1.00 avg
        Mutations:       2
        Results:         2
        Kills:           2
        Alive:           0
        Timeouts:        0
        Runtime:         4.00s
        Killtime:        2.00s
        Efficiency:      50.00%
        Mutations/s:     0.50
        Coverage:        100.00%
      STR
    end
  end
end
