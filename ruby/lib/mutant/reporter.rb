# frozen_string_literal: true

module Mutant
  # Abstract base class for reporters
  class Reporter
    include AbstractType

    # Write warning message
    #
    # @param [String] message
    #
    # @return [self]
    abstract_method :warn

    # Report start
    #
    # @param [Env] env
    #
    # @return [self]
    abstract_method :start

    # Report test start
    #
    # @param [Env] env
    #
    # @return [self]
    abstract_method :test_start

    # Report final state
    #
    # @param [Runner::Collector] collector
    #
    # @return [self]
    abstract_method :report

    # Report final test state
    #
    # @param [Runner::Collector] collector
    #
    # @return [self]
    abstract_method :test_report

    # Report progress on object
    #
    # @param [Object] object
    #
    # @return [self]
    abstract_method :progress

    # Report progress on object
    #
    # @param [Object] object
    #
    # @return [self]
    abstract_method :test_progress

    # Report verification start
    #
    # @param [Env] env
    #
    # @return [self]
    abstract_method :verification_start

    # Report verification progress
    #
    # @param [Parallel::Status] status
    #
    # @return [self]
    abstract_method :verification_progress

    # Report verification result
    #
    # @param [Verification::Result] result
    #
    # @return [self]
    abstract_method :verification_report

    # The reporter delay
    #
    # @return [Float]
    abstract_method :delay

  end # Reporter
end # Mutant
