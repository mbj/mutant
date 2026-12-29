# frozen_string_literal: true

module Mutant
  # Records the Ruby warnings that reach the standard error stream
  #
  # This records in place of the method that prints the warnings, behind any
  # override of `Warning.warn`, so that projects and tests can filter warnings.
  #
  # There is no way to stop recording, as this runs in the process of a single
  # mutation.
  class WarningRecorder
    include Anima.new(:stderr, :warning)

    # Recorded warnings
    #
    # @return [Array<String>]
    attr_reader :messages

    def initialize(**)
      super

      @messages = []
    end

    # Start recording
    #
    # @return [self]
    def install = tap { warning.prepend(override) }

    # Record warning
    #
    # A test that captures the standard error stream expects the warning. Ruby 3.3
    # also calls this with the warnings of disabled categories.
    #
    # @param [String] message
    # @param [Symbol, nil] category
    #
    # @return [undefined]
    def record(message, category: nil)
      messages << message if $stderr.equal?(stderr) && (category.nil? || warning[category])
    end

  private

    def override
      recorder = self
      message  = message_only?

      Module.new do
        define_method(:warn) do |text, **options|
          recorder.record(text, **options)
          message ? super(text) : super(text, **options)
        end
      end
    end

    # Projects can replace the method with one that takes no category
    def message_only?
      warning.instance_method(:warn).parameters in [[:req, _name]]
    end
  end # WarningRecorder
end # Mutant
