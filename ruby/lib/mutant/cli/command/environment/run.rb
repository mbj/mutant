# frozen_string_literal: true

module Mutant
  module CLI
    class Command
      class Environment
        class Run < self
          NAME              = 'run'
          SHORT_DESCRIPTION = 'Run code analysis'
          SUBCOMMANDS       = EMPTY_ARRAY

          NO_TESTS_MESSAGE = <<~'MESSAGE'
            ===============
            Mutant found no tests available for mutation testing.
            Mutation testing cannot be started.

            This can have various reasons:

            * You did not setup an integration, see:
              https://github.com/mbj/mutant/blob/main/docs/configuration.md#integration
            * You set environment variables like RSPEC_OPTS that filter out all tests.
            * You set configuration optiosn like `config.filter_run :focus` which do
              make rspec to not report any test.
            ===============
          MESSAGE

          NO_SUBJECTS_MESSAGE = <<~'MESSAGE'
            ===============
            Mutant found no subjects to mutate.
            Mutation testing cannot be started.

            This can have various reasons:

            * You did not specify a subject expression, see:
              https://github.com/mbj/mutant/blob/main/docs/configuration.md#matcher
            * Your subject expressions, or `--start-subject`, do not match any method.
              Check them for typos.
            * The code they match is not loaded, see:
              https://github.com/mbj/mutant/blob/main/docs/configuration.md#requires
            * All matching subjects are ignored, or disabled via `mutant:disable`.

            To list the subjects mutant finds, run `mutant environment subject list`.
            ===============
          MESSAGE

          INCOMPLETE_MESSAGE = 'Stopped before all mutations ran, exiting nonzero!'

        private

          def action
            bootstrap
              .bind(&method(:verify_usage))
              .bind(&method(:validate_tests))
              .bind(&method(:validate_subjects))
              .bind(&method(:analyze))
              .bind(&method(:from_result))
          end

          def analyze(environment) = Mutation::Runner.call(environment)

          def validate_tests(environment)
            if environment.integration.available_tests.empty?
              Either::Left.new(NO_TESTS_MESSAGE)
            else
              Either::Right.new(environment)
            end
          end

          # A diff without changes to any subject is a success, and the result reports
          # the subjects that mutant skipped
          def validate_subjects(environment)
            if [environment.subjects, environment.skipped_subjects, environment.config.matcher.diffs].all?(&:empty?)
              Either::Left.new(NO_SUBJECTS_MESSAGE)
            else
              Either::Right.new(environment)
            end
          end

          def from_result(result)
            if !result.success?
              Either::Left.new(failure_message(result))
            elsif result.complete?
              Either::Right.new(nil)
            else
              Either::Left.new(INCOMPLETE_MESSAGE)
            end
          end

          def failure_message(result)
            failed = result.failed_subject_results

            if failed.empty?
              'Skipped subjects detected, exiting nonzero!'
            elsif failed.all?(&:unexpectedly_covered?)
              'Fully covered pending subjects detected, exiting nonzero!'
            else
              'Uncovered mutations detected, exiting nonzero!'
            end
          end

          def verify_usage(environment)
            environment.config.usage.verify.fmap { environment }
          end
        end # Run
      end # Environment
    end # Command
  end # CLI
end # Mutant
