# frozen_string_literal: true

module Mutant
  module CLI
    class Command
      class Environment
        class Test < self
          NAME              = 'test'
          SHORT_DESCRIPTION = 'test subcommands'

        private

          def parse_remaining_arguments(arguments)
            arguments.each(&method(:add_integration_argument))
            Either::Right.new(self)
          end

          def bootstrap
            env = Env.empty(world, @config)

            env
              .record(:config) { Config.load(cli_config: @config, path: @config_path, world:) }
              .bind { |config| Bootstrap.call_test(env.with(config:)) }
          end

          class List < self
            NAME              = 'list'
            SHORT_DESCRIPTION = 'List tests detected in the environment'
            SUBCOMMANDS       = EMPTY_ARRAY

          private

            def action
              bootstrap.fmap(&method(:list_tests))
            end

            def list_tests(env)
              tests = env.integration.all_tests
              print('All tests in environment: %d' % tests.length)
              tests.each do |test|
                print(test.identification)
              end
            end
          end

          class Run < self
            NAME              = 'run'
            SHORT_DESCRIPTION = 'Run tests'
            SUBCOMMANDS       = EMPTY_ARRAY

          private

            def action
              bootstrap
                .bind(&Mutant::Test::Runner.public_method(:call))
                .bind(&method(:from_result))
            end

            def from_result(result)
              if !result.success?
                Either::Left.new('Test failures, exiting nonzero!')
              elsif result.complete?
                Either::Right.new(nil)
              else
                Either::Left.new('Stopped before all tests ran, exiting nonzero!')
              end
            end

            # Alias to root mount
            class Root < self
              NAME        = 'test'
              SUBCOMMANDS = EMPTY_ARRAY

            private

              # `mutant test run` is the same as `mutant test`
              def parse(arguments)
                super(arguments.first.eql?('run') ? arguments.drop(1) : arguments)
              end
            end
          end

          # Takes subject expressions as arguments, like `mutant run`
          class Unselected < Environment
            NAME              = 'unselected'
            SHORT_DESCRIPTION = 'List tests that no subject selects'
            SUBCOMMANDS       = EMPTY_ARRAY

          private

            def action
              bootstrap.bind(&method(:list_tests))
            end

            def list_tests(env)
              return Either::Left.new(Environment::Run::NO_SUBJECTS_MESSAGE) if env.subjects.empty?

              available  = env.integration.available_tests
              unselected = available.reject(&env.selected_tests.public_method(:include?))

              print("Unselected tests in environment: #{unselected.length} of #{available.length}")
              unselected.each do |test|
                print("#{test.identification} (#{test.expressions.to_set(&:syntax).join(', ')})")
              end

              Either::Right.new(nil)
            end
          end

          SUBCOMMANDS = [List, Run, Unselected].freeze
        end # Test
      end # Environment
    end # Command
  end # CLI
end # Mutant
