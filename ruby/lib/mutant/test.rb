# frozen_string_literal: true

module Mutant
  # Abstract base class for test that might kill a mutation
  class Test
    include Anima.new(
      :expressions,
      :group_locations,
      :id,
      :locations
    )

    TEST_METHOD = /\Atest/

    private_constant(*constants(false))

    # Initialize object
    #
    # @param [Array<String>] group_locations
    #   the definitions of the groups that run the test, such as an RSpec context
    #   or a test class. A group can run tests that are defined elsewhere.
    #
    # @return [undefined]
    def initialize(group_locations: EMPTY_ARRAY, **attributes)
      super
    end

    # Identification string
    #
    # @return [String]
    alias_method :identification, :id

    # Every location a per test coverage recording may name a test method by
    #
    # These are its line locations, and its file for the coverage recorded for
    # the file as a whole. Only for test frameworks that simplecov supports.
    # With others, it credits everything the suite runs to one test file.
    #
    # @param [Class] klass
    # @param [Symbol] method_name
    #
    # @return [Array<String>]
    def self.method_locations(klass:, method_name:)
      [
        *line_locations(klass:, method_name:),
        *klass.instance_method(method_name).source_location&.first
      ]
    end

    # Its line with its name appended when other tests share that line, and its
    # line alone when none do. A method without a source location goes by its
    # name.
    #
    # @param [Class] klass
    # @param [Symbol] method_name
    #
    # @return [Array<String>]
    def self.line_locations(klass:, method_name:)
      name       = "#{klass}##{method_name}"
      path, line = klass.instance_method(method_name).source_location

      return [name] unless path

      ["#{path}:#{line}[#{name}]", "#{path}:#{line}"]
    end

    # Locations of a test class and of its methods that are not tests
    #
    # @param [Class] klass
    #
    # @return [Array<String>]
    def self.class_locations(klass)
      methods = [*klass.instance_methods(false), *klass.private_instance_methods(false)].grep_v(TEST_METHOD)

      [constant_location(klass), *methods.to_set { |name| klass.instance_method(name).source_location }]
        .reject { |location| location.nil? || location.empty? }
        .map { |path, line| "#{path}:#{line}" }
    end

    # Test frameworks also name classes by a description, such as the tested class
    def self.constant_location(klass)
      name = klass.name

      Object.const_source_location(name) if Object.const_get(name).equal?(klass)
    rescue NameError, TypeError
      nil
    end
    private_class_method :constant_location

  end # Test
end # Mutant
