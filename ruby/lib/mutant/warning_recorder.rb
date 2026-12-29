# frozen_string_literal: true

module Mutant
  # Records the Ruby warnings that reach the standard error stream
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
    def install = tap { warning.singleton_class.prepend(override) }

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
      emit     = emitter
      recorder = self

      Module.new do
        define_method(:warn) do |message, **options|
          recorder.record(message, **options)
          emit.call(message, **options)
        end
      end
    end

    # Projects can replace the method with one that takes no category
    def emitter
      original = warning.public_method(:warn)

      original.arity.equal?(1) ? ->(message, **) { original.call(message) } : original
    end
  end # WarningRecorder
end # Mutant
