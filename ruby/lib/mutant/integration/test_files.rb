# frozen_string_literal: true

module Mutant
  class Integration
    # Test files of test frameworks that do not find them on their own
    class TestFiles
      include Anima.new(:arguments, :default_pattern, :world)

      DIRECTORY_PATTERN = '**/{test_*,*_test}.rb'
      NOT_FOUND         = 'No test files found for the integration argument: %s'
      VENDOR            = '/vendor/'

      private_constant(*constants(false))

      class Error < RuntimeError; end

      # Require the test files
      #
      # Arguments are files, directories or patterns, and replace the default
      # pattern.
      #
      # @return [undefined]
      #
      # @raise [Error]
      #   when there are no test files for an argument
      def load
        paths.each { |path| world.kernel.require(path.expand_path.to_s) }
      end

    private

      def paths
        arguments.empty? ? glob(default_pattern) : arguments.flat_map(&method(:argument_paths))
      end

      def argument_paths(argument)
        path = world.pathname.new(argument)
        return path if path.file?

        paths = glob(path).flat_map { |match| match.directory? ? glob(match.join(DIRECTORY_PATTERN)) : match }

        fail Error, NOT_FOUND % argument if paths.empty?

        paths
      end

      def glob(pattern)
        world.pathname.glob(pattern).reject { |path| path.to_s.include?(VENDOR) }
      end
    end # TestFiles
  end # Integration
end # Mutant
