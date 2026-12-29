# frozen_string_literal: true

module Mutant
  # Verification that the tests of each subject pass on its original code
  #
  # The original code is inserted the way a mutation is, so failures point to
  # tests that do not pass, or to a problem of mutant with the code base.
  module Verification
    # A test that times out or aborts does not pass
    COVERAGE_CRITERIA = { process_abort: false, test_result: true, timeout: false }.freeze

    private_constant(*constants(false))

    # Run verification
    #
    # @param [Env] env
    #
    # @return [Either<String, Result>]
    def self.call(env)
      env      = verification_env(env)
      reporter = env.config.reporter

      reporter.verification_start(env)

      Either::Right.new(
        env
          .record(:verification) { run_driver(reporter, async_driver(env)) }
          .tap { |result| env.record(:report) { reporter.verification_report(result) } }
      )
    end

    def self.verification_env(env)
      config = env.config

      env.with(
        config:    config.with(coverage_criteria: config.coverage_criteria.with(COVERAGE_CRITERIA)),
        mutations: env.mutations.reject(&:evil?)
      )
    end
    private_class_method :verification_env

    # rubocop:disable Metrics/MethodLength
    def self.async_driver(env)
      Parallel.async(
        config: Parallel::Config.new(
          block:            env.public_method(:cover_index),
          capture_output:   !env.config.debug_worker,
          jobs:             env.config.jobs,
          on_process_start: env.public_method(:emit_mutation_worker_process_start),
          process_name:     'mutant-verification-process',
          sink:             Sink.new(env:),
          source:           Parallel::Source::Array.new(jobs: env.mutations.each_index.to_a),
          thread_name:      'mutant-verification-thread',
          timeout:          nil
        ),
        world:  env.world
      )
    end
    private_class_method :async_driver
    # rubocop:enable Metrics/MethodLength

    def self.run_driver(reporter, driver)
      Signal.trap('INT') do
        driver.stop
      end

      loop do
        status = driver.wait_timeout(reporter.delay)
        break status.payload if status.done?
        reporter.verification_progress(status)
      end
    end
    private_class_method :run_driver

    # Result of a verification, with one mutation result per subject
    class Result < Mutant::Result::Env
      # Test if the tests of all subjects pass
      #
      # @return [Boolean]
      def success? = failed_subject_results.empty? && env.skipped_subjects.empty?

      # Amount of subjects to verify
      #
      # @return [Integer]
      def amount_mutations = env.mutations.length

      # Amount of verified subjects
      #
      # @return [Integer]
      def amount_mutation_results = subject_results.length

      # Amount of subjects that pass because there are no tests to run
      #
      # @return [Integer]
      def amount_untested = subject_results.count { |subject_result| subject_result.tests.empty? }
    end # Result

    # Sink that does not write sessions, as there are no alive mutations to inspect
    class Sink < Mutation::Runner::Sink
      # Verification status
      #
      # @return [Result]
      def status
        Result.new(
          env:,
          runtime:         env.world.timer.now - @start,
          subject_results: @subject_results.values
        )
      end

    private

      def flush_session; end
    end # Sink
  end # Verification
end # Mutant
