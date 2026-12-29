# frozen_string_literal: true

module Mutant
  class Subject
    # Attribute readers defined with `attr_reader` or `attr_accessor`
    class AttributeReaders
      include Anima.new(:raw)

      # Test if calling the method only reads the instance variable of that name
      #
      # Ruby has no direct way to ask this. Methods written in Ruby have an
      # instruction sequence, and methods written in C have no source location.
      # Attribute readers are the only methods with a location but no instructions.
      #
      # @param [Symbol] name
      #
      # @return [Boolean]
      def include?(name)
        method = unsigned(raw.instance_method(name))

        method.original_name.equal?(name) &&
          !method.source_location.nil? &&
          RubyVM::InstructionSequence.of(method).nil?
      rescue NameError
        false
      end

    private

      def unsigned(method)
        T::Private::Methods.signature_for_method(method)&.method || method
      end
    end # AttributeReaders
  end # Subject
end # Mutant
