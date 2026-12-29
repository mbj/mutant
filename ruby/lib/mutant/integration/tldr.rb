# frozen_string_literal: true

require 'mutant'
require 'tldr'
require 'mutant/tldr/coverage'

class TLDR
  module Run
    # Prevent autorun from running tests when the VM closes
    #
    # Mutant needs control about the exit status of the VM and
    # the moment of test execution
    #
    # @api private
    #
    # @return [nil]
    def self.at_exit!(*); end
  end # Run

  class ArgvParser
    # Prevent autorun from parsing the arguments of mutant
    #
    # @api private
    #
    # @return [nil]
    def parse(*); end
  end # ArgvParser
end # TLDR

module Mutant
  class Integration
    # tldr integration
    class Tldr < self
      IDENTIFICATION_FORMAT = 'tldr:%s#%s'

      # Take precedence over the `.tldr.yml` of the project
      CONFIG_OPTIONS = {
        cli_defaults: true,
        config_path:  ::TLDR::Config::DEFAULT_YAML_PATH,
        fail_fast:    false,
        no_prepend:   true,
        parallel:     false,
        reporter:     'Mutant::Integration::Tldr::Reporter',
        timeout:      -1,
        warnings:     false
      }.freeze

      FINISHED = :mutant_tldr_finished

      # Reporter that prints failing tests, and passes the result to the test case
      class Reporter
        def after_test(result)
          return unless result.failing?

          test = result.test

          puts(IDENTIFICATION_FORMAT % [test.test_class, test.method_name])
          puts(result.error.full_message(highlight: false))
        end

        def after_suite(results) = throw(FINISHED, results.none?(&:failing?))
      end # Reporter

      # Compose a test class with one of its test methods
      class TestCase
        include Adamantium, Anima.new(:tldr_test)

        STRATEGY = ::TLDR::Strategizer::Strategy.new(parallel?: false).freeze

        # Identification string
        #
        # @return [String]
        def identification = IDENTIFICATION_FORMAT % [klass, tldr_test.method_name]
        memoize :identification

        # Run test case
        #
        # The runner of tldr exits after the test, unless the reporter prevents it.
        # It also does not rescue exceptions like SystemStackError, or the
        # SystemExit of code that exits, which count as test failures.
        #
        # @param [TLDR::Config] config
        #
        # @return [Boolean]
        #
        # rubocop:disable Lint/RescueException
        def call(config)
          catch(FINISHED) do
            ::TLDR::Runner.new.run(config, ::TLDR::Plan.new([tldr_test], STRATEGY))
          end
        rescue NoMemoryError, SignalException
          raise
        rescue Exception => exception
          puts(identification)
          puts(exception.full_message(highlight: false))
          false
        end
        # rubocop:enable Lint/RescueException

        # Every location a recording may name the test method by
        #
        # @return [Array<String>]
        def locations = Test.line_locations(klass:, method_name: tldr_test.method_name)

        # @return [Array<String>]
        def group_locations = Test.class_locations(klass)

        # Parse expressions
        #
        # @param [ExpressionParser] parser
        #
        # @return [Array<Expression>]
        def expressions(parser)
          klass.resolve_cover_expressions.to_a.map do |value|
            parser.call(expand_constant(value)).from_right
          end
        end

      private

        def klass = tldr_test.test_class

        def expand_constant(value)
          case value
          when Class, Module
            "#{value.name}*"
          else
            value
          end
        end
      end # TestCase

      private_constant(*constants(false) - %i[Reporter])

      # Setup integration
      #
      # @return [self]
      def setup
        all_tests_index

        self
      end

      # Call test integration
      #
      # @param [Array<Test>] tests
      #
      # @return [Result::Test]
      def call(tests)
        test_cases = tests.map(&all_tests_index.public_method(:fetch))
        start      = timer.now

        passed = test_cases.all? { |test_case| test_case.call(config) }

        Result::Test.new(
          job_index: nil,
          output:    LogCapture::String.new(content: ''),
          passed:,
          runtime:   timer.now - start
        )
      end

      # All tests exposed by this integration
      #
      # @return [Array<Test>]
      def all_tests = all_tests_index.keys
      memoize :all_tests

      alias_method :available_tests, :all_tests

    private

      def all_tests_index
        all_test_cases.to_h do |test_case|
          [construct_test(test_case), test_case]
        end
      end
      memoize :all_tests_index

      def construct_test(test_case)
        Test.new(
          expressions:     test_case.expressions(expression_parser),
          group_locations: test_case.group_locations,
          id:              test_case.identification,
          locations:       test_case.locations
        )
      end

      # Planning loads the test helper and the tests, and changes $VERBOSE
      def all_test_cases
        verbose = $VERBOSE

        ::TLDR::Planner.new.plan(config.dup).tests.map do |test|
          TestCase.new(tldr_test: test)
        end
      ensure
        $VERBOSE = verbose
      end

      def config = ::TLDR::Config.new(**CONFIG_OPTIONS, seed: world.random.srand)
      memoize :config
    end # Tldr
  end # Integration
end # Mutant
