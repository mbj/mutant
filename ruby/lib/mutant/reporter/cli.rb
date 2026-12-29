# frozen_string_literal: true

module Mutant
  class Reporter
    # Reporter that reports in human readable format
    class CLI < self
      include Anima.new(:print_progress, :print_warnings, :output, :format)

      # Build reporter
      #
      # @param [IO] output
      #
      # @return [Reporter::CLI]
      def self.build(output)
        tty = output.respond_to?(:tty?) && output.tty?

        new(
          format:         Format::Progressive.new(tty:, output_io: output),
          print_progress: true,
          print_warnings: false,
          output:
        )
      end

      # Report start
      #
      # @param [Env] env
      #
      # @return [self]
      def start(env) = tap { write(format.start(env)) }

      # Report test start
      #
      # @param [Env] env
      #
      # @return [self]
      def test_start(env) = tap { write(format.test_start(env)) }

      # Report verification start
      #
      # @param [Env] env
      #
      # @return [self]
      def verification_start(env) = tap { write(format.verification_start(env)) }

      # Report progress object
      #
      # @param [Parallel::Status] status
      #
      # @return [self]
      def progress(status) = tap { write(format.progress(status)) if print_progress }

      # Report progress object
      #
      # @return [self]
      def test_progress(status) = tap { write(format.test_progress(status)) if print_progress }

      # Report verification progress
      #
      # @param [Parallel::Status] status
      #
      # @return [self]
      def verification_progress(status) = tap { write(format.verification_progress(status)) if print_progress }

      # Report delay in seconds
      #
      # @return [Float]
      def delay = format.delay

      # Report warning
      #
      # @param [String] message
      #
      # @return [self]
      def warn(message) = tap { output.puts(message) if print_warnings }

      # Report env
      #
      # @param [Result::Env] env
      #
      # @return [self]
      def report(env)
        write_final(:progress, env)
        Printer::EnvResult.call(output:, object: env)
        self
      end

      # Report env
      #
      # @param [Result::Env] env
      #
      # @return [self]
      def test_report(env)
        write_final(:test_progress, env)
        Printer::Test::EnvResult.call(output:, object: env)
        self
      end

      # Report verification result
      #
      # @param [Verification::Result] result
      #
      # @return [self]
      def verification_report(result)
        write_final(:verification_progress, result)
        Printer::Verification::Result.call(output:, object: result)
        self
      end

    private

      def write(frame)
        output.write(frame)
      end

      def write_final(progress, result)
        return unless format.tty

        status = Parallel::Status.new(
          active_jobs: Set.new,
          done:        true,
          payload:     result
        )
        write(format.public_send(progress, status))
        output.puts
      end

    end # CLI
  end # Reporter
end # Mutant
