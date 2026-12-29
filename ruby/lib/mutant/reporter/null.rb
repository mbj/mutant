# frozen_string_literal: true

module Mutant
  class Reporter

    # Null reporter
    class Null < self
      include Equalizer.new

      # Ignore the warning
      #
      # @return [self]
      def warn(_message) = self

      # Ignore the result
      #
      # @return [self]
      def report(_env_result) = self

      # Ignore the start
      #
      # @return [self]
      def start(_env) = self

      # Ignore the progress
      #
      # @return [self]
      def progress(_status) = self

    end # Null
  end # Reporter
end # Mutant
