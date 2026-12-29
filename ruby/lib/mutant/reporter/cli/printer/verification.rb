# frozen_string_literal: true

module Mutant
  class Reporter
    class CLI
      class Printer
        class Verification < self
          # Env printer
          class Env < self
            delegate :amount_subjects, :config

            # Run printer
            #
            # @return [undefined]
            def run
              info('Verification environment:')
              visit(Config, config)
              info('Subjects:        %s', amount_subjects)
            end
          end # Env

          # Verification result printer
          class Result < self
            delegate(
              :amount_mutation_results,
              :amount_mutations,
              :amount_mutations_alive,
              :amount_untested,
              :env,
              :failed_subject_results,
              :killtime,
              :runtime
            )

            FAILED_EXPLANATION  = 'The tests of these subjects do not pass on the original code:'
            SKIPPED_EXPLANATION = 'Mutant failed to generate the mutations of these subjects:'

            FORMATS = [
              [:info,   'Subjects:        %s',     :amount_mutations       ],
              [:info,   'Verified:        %s',     :amount_mutation_results],
              [:status, 'Failed:          %s',     :amount_mutations_alive ],
              [:status, 'Skipped:         %s',     :amount_skipped         ],
              [:info,   'Untested:        %s',     :amount_untested        ],
              [:info,   'Runtime:         %0.2fs', :runtime                ],
              [:info,   'Killtime:        %0.2fs', :killtime               ]
            ].each(&:freeze)

            private_constant(*constants(false))

            # Run printer
            #
            # @return [undefined]
            def run
              print_failed
              print_skipped
              FORMATS.each do |report, format, value|
                __send__(report, format, __send__(value))
              end
            end

          private

            def print_failed
              return if failed_subject_results.empty?

              puts(FAILED_EXPLANATION)
              visit_collection(SubjectResult, failed_subject_results)
            end

            def print_skipped
              return if skipped_subjects.empty?

              puts(SKIPPED_EXPLANATION)
              skipped_subjects.each { |subject| puts(subject.identification) }
            end

            def amount_skipped = skipped_subjects.length

            def skipped_subjects = env.skipped_subjects
          end # Result

          # Namespace for progressive verification status output
          module StatusProgressive
            # Pipe output format (non-TTY)
            class Pipe < Printer::StatusProgressive::Pipe
              FORMAT = 'progress: %02d/%02d failed: %d runtime: %0.02fs killtime: %0.02fs subjects/s: %0.02f'
            end # Pipe

            # TTY output format with progress bar
            class Tty < Printer::StatusProgressive::Tty
              FORMAT = '%s %d/%d (%5.1f%%) %s failed: %d %0.1fs %0.2f/s'
              PREFIX = 'VERIFYING'
            end # Tty
          end # StatusProgressive
        end # Verification
      end # Printer
    end # CLI
  end # Reporter
end # Mutant
