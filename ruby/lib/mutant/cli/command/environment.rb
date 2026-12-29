# frozen_string_literal: true

module Mutant
  module CLI
    class Command
      # rubocop:disable Metrics/ClassLength
      class Environment < self
        NAME                  = 'environment'
        SHORT_DESCRIPTION     = 'Environment subcommands'
        MATCHER_EXPRESSIONS = [
          [:ignore, '--ignore-subject EXPRESSION', 'Ignore subjects that match EXPRESSION as prefix'],
          [:pending, '--pending-subject EXPRESSION',
           'Expect alive mutations in subjects that match EXPRESSION as prefix'],
          [:start_expressions, '--start-subject EXPRESSION', 'Start mutation testing at a specific subject']
        ].freeze

        SELECTION_DESCRIPTION = 'Select tests via STRATEGY: auto|expression|context_map'

        OPTIONS =
          %i[
            add_environment_options
            add_runner_options
            add_integration_options
            add_matcher_options
            add_selection_options
            add_reporter_options
            add_usage_options
          ].freeze

      private

        def initialize(_attributes)
          super
          @config = Config::EMPTY
        end

        def bootstrap
          env = Env.empty(world, @config)

          env
            .record(:config) { Config.load(cli_config: @config, path: @config_path, world:) }
            .bind { |config| Bootstrap.call(env.with(config:)) }
        end

        def parse_remaining_arguments(arguments)
          Mutant.traverse(@config.expression_parser, arguments)
            .fmap do |expressions|
              matcher(subjects: expressions)
              self
            end
        end

        def set(**attributes)
          @config = @config.with(attributes)
        end

        def matcher(**attributes)
          set(matcher: @config.matcher.with(attributes))
        end

        def add(attribute, value)
          set(attribute => @config.public_send(attribute) + [value])
        end

        def add_matcher(attribute, value)
          set(matcher: @config.matcher.add(attribute, value))
        end

        def effective_options
          instance_of?(Environment) ? EMPTY_ARRAY : super
        end

        # rubocop:disable Metrics/MethodLength
        def add_environment_options(parser)
          parser.separator('Environment:')
          parser.on('-c', '--config PATH', 'Load the configuration from PATH') do |path|
            @config_path = path
          end
          parser.on('-I', '--include DIRECTORY', 'Add DIRECTORY to $LOAD_PATH') do |directory|
            add(:includes, directory)
          end
          parser.on('-r', '--require NAME', 'Require file with NAME') do |name|
            add(:requires, name)
          end
          parser.on('--env KEY=VALUE', 'Set environment variable') do |value|
            match = ENV_VARIABLE_KEY_VALUE_REGEXP.match(value) || fail("Invalid env variable: #{value.inspect}")
            set(
              environment_variables: @config.environment_variables.merge(match[:key] => match[:value])
            )
          end
        end
        # rubocop:enable Metrics/MethodLength

        def add_integration_options(parser)
          parser.separator('Integration:')

          parser.on('--use INTEGRATION', 'deprecated alias for --integration', &method(:assign_integration_name))
          parser.on('--integration NAME', 'Use test integration with NAME', &method(:assign_integration_name))

          parser.on(
            '--integration-argument ARGUMENT', 'Pass ARGUMENT to integration',
            &method(:add_integration_argument)
          )
        end

        def add_integration_argument(value)
          config = @config.integration
          set(integration: config.with(arguments: config.arguments + [value]))
        end

        def assign_integration_name(name)
          set(integration: @config.integration.with(name:))
        end

        def add_matcher_options(parser)
          parser.separator('Matcher:')

          MATCHER_EXPRESSIONS.each { |arguments| add_matcher_expression(parser, *arguments) }
          parser.on('--since REVISION', 'Only select subjects changed since REVISION') do |revision|
            add_matcher(:diffs, Repository::Diff.new(to: revision, world:))
          end
        end

        def add_matcher_expression(parser, attribute, *description)
          parser.on(*description) do |pattern|
            add_matcher(attribute, @config.expression_parser.call(pattern).from_right)
          end
        end

        def add_selection_options(parser)
          parser.separator('Selection:')

          parser.on('--selection STRATEGY', Config::Selection::STRATEGIES, SELECTION_DESCRIPTION) do |strategy|
            selection(strategy:)
          end

          parser.on('--selection-path PATH', 'Read the coverage report from PATH') do |path|
            selection(path:)
          end
        end

        def selection(**attributes)
          set(selection: @config.selection.with(attributes))
        end

        # rubocop:disable Metrics/MethodLength
        def add_runner_options(parser)
          parser.separator('Runner:')

          parser.on('--[no-]fail-fast', 'Fail fast') do |fail_fast|
            set(fail_fast:)
          end
          parser.on('-j', '--jobs NUMBER', 'Number of kill jobs. Defaults to number of processors.') do |number|
            set(jobs: Integer(number, 10))
          end
          parser.on('-t', '--mutation-timeout NUMBER', 'Per mutation analysis timeout') do |number|
            set(mutation: @config.mutation.with(timeout: Float(number)))
          end
          parser.on('--debug-worker', 'Run a single worker with access to the terminal, to debug it') do
            set(debug_worker: true)
          end
        end
        # rubocop:enable Metrics/MethodLength

        def add_reporter_options(parser)
          parser.separator('Reporting:')

          parser.on('--print-warnings', 'Print warnings') do
            set(reporter: @config.reporter.with(print_warnings: true))
          end
        end

        def add_usage_options(parser)
          parser.separator('Usage:')

          parser.accept(Usage, Usage::CLI_REGEXP) do |value|
            Usage.parse(value).from_right
          end

          parser.on(
            '--usage USAGE_TYPE',
            Usage,
            'License usage: opensource|commercial'
          ) { |usage| set(usage:) }
        end
      end # Run
      # rubocop:enable Metrics/ClassLength
    end # Command
  end # CLI
end # Mutant
