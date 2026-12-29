# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      module NamedValue

        # Mutation emitter to handle named value access nodes
        class Access < Node

          handle(:gvar, :cvar, :lvar, :self)

        private

          def dispatch
            emit_singletons
          end

          # Named value access emitter for instance variables
          class Ivar < Access
            handle(:ivar)

            children :name

          private

            def dispatch
              super
              emit_attribute_reader
              emit_local_variable(attribute_name)
            end

            def emit_attribute_reader
              return unless attribute_readers.include?(attribute_name)

              emit(s(:send, reader_receiver, attribute_name))
            end

            def reader_receiver = (N_SELF if KEYWORDS.include?(attribute_name))

            def attribute_name = name[1..].to_sym
          end # Ivar

        end # Access
      end # NamedValue
    end # Node
  end # Mutator
end # Mutant
