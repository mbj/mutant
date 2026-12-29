# frozen_string_literal: true

module Mutant
  module CLI
    class Command
      class Environment
        class Verify < Run
          NAME              = 'verify'
          SHORT_DESCRIPTION = 'Run the tests of each subject on the original code'
          SUBCOMMANDS       = EMPTY_ARRAY

        private

          def analyze(environment) = Verification.call(environment)

          def from_result(result)
            if result.success?
              Either::Right.new(nil)
            else
              Either::Left.new('Verification failed, exiting nonzero!')
            end
          end
        end # Verify
      end # Environment
    end # Command
  end # CLI
end # Mutant
