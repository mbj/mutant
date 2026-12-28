# frozen_string_literal: true

module Mutant
  # Abstract base class for test that might kill a mutation
  class Test
    include Anima.new(
      :expressions,
      :id,
      :locations
    )

    # Identification string
    #
    # @return [String]
    alias_method :identification, :id

    # Every location a per test coverage recording may name a test method by
    #
    # Its line with its name appended when other tests share that line, its
    # line alone when none do, and its file for the coverage recorded for the
    # file as a whole. A method without a source location goes by its name.
    #
    # @param [Class] klass
    # @param [Symbol] method_name
    #
    # @return [Array<String>]
    def self.method_locations(klass:, method_name:)
      name       = "#{klass}##{method_name}"
      path, line = klass.instance_method(method_name).source_location

      return [name] unless path

      ["#{path}:#{line}[#{name}]", "#{path}:#{line}", path]
    end

  end # Test
end # Mutant
