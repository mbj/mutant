# frozen_string_literal: true

module Mutant
  class Reporter
    class CLI
      class Printer
        # Full env result reporter
        class EnvResult < self
          delegate(:env, :failed_subject_results)

          SKIPPED_EXPLANATION = 'Mutant failed to generate the mutations of these subjects:'

          SEPARATOR       = '-----------------------'
          MORE_MESSAGE    = '(%d more alive mutation(s), use `mutant session subject %s` to see all details)'
          STATS_FORMAT    = 'tests: %d, runtime: %.2fs, killtime: %.2fs'
          NO_DIFF_MESSAGE = 'BUG: No diff generated, please report circumstances to https://github.com/mbj/mutant'

          UNTESTED_EXPLANATION = <<~'MESSAGE'
            Subjects without tests detected, exiting nonzero!
            Mutant selected no tests for these subjects, so it did not run their mutations.
            They count as alive. Add tests for the subjects, or check why mutant did not
            select the existing ones:
            https://github.com/mbj/mutant/blob/main/docs/test-selection.md
          MESSAGE

          ORIGINAL_CODE_EXPLANATION = <<~'MESSAGE'
            The tests of these subjects do not pass on the original code. Mutant cannot trust
            the kills of their mutations:
          MESSAGE

          TIMEOUT_FORMAT = '%s (ran into the timeout of %0.9g seconds)'

          private_constant(*constants(false) - %i[SKIPPED_EXPLANATION])

          # Run printer
          #
          # @return [undefined]
          def run
            covered, uncovered = failed_subject_results.partition(&:unexpectedly_covered?)
            untested, tested   = uncovered.partition { |subject_result| subject_result.tests.empty? }

            print_subjects(AliveResults::ALIVE_EXPLANATION, tested, :print_subject_summary)
            print_subjects(UNTESTED_EXPLANATION, untested, :print_untested_subject)
            print_subjects(AliveResults::COVERED_EXPLANATION, covered, :print_subject)
            visit(EnvProgress, object)
            print_subjects(ORIGINAL_CODE_EXPLANATION, original_failures, :print_original_failure)
            print_subjects(SKIPPED_EXPLANATION, env.skipped_subjects, :print_subject)
          end

        private

          def print_subjects(explanation, subject_results, printer)
            return if subject_results.empty?

            puts(explanation)
            subject_results.each(&method(printer))
          end

          def print_subject(subject) = status(subject.identification)

          def print_untested_subject(subject_result)
            amount = subject_result.amount_mutations_alive

            status("#{subject_result.identification} (#{amount} #{amount.equal?(1) ? 'mutation' : 'mutations'})")
          end

          def original_failures = failed_subject_results.select(&method(:original_failure))

          def print_original_failure(subject_result)
            timeout = original_failure(subject_result).mutation_result.isolation_result.timeout
            identification = subject_result.identification

            status(timeout ? TIMEOUT_FORMAT % [identification, timeout] : identification)
          end

          def original_failure(subject_result)
            subject_result.uncovered_results.detect { |coverage_result| !coverage_result.evil? }
          end

          def print_subject_summary(subject_result)
            uncovered = subject_result.uncovered_results

            if original_failure(subject_result)
              SubjectResult.call(output:, object: subject_result)
              return
            end

            print_subject_line(subject_result)
            print_mutation_diff(uncovered.first.mutation_result)

            remaining = uncovered.length - 1

            return unless remaining.positive?

            puts(MORE_MESSAGE % [remaining, subject_result.expression_syntax])
          end

          def print_subject_line(subject_result)
            status(subject_result.identification)
            puts(STATS_FORMAT % [subject_result.tests.length, subject_result.runtime, subject_result.killtime])
          end

          def print_mutation_diff(mutation_result)
            puts(mutation_result.mutation_identification)
            puts(SEPARATOR)
            diff = mutation_result.mutation_diff

            if diff
              output.write(color? ? colorize_diff(diff) : diff)
            else
              puts(NO_DIFF_MESSAGE)
            end
            puts(SEPARATOR)
          end
        end # EnvResult
      end # Printer
    end # CLI
  end # Reporter
end # Mutant
