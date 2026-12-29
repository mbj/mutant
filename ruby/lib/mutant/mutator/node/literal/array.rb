# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      class Literal < self
        # Mutator for array literals
        class Array < self

          handle(:array)

          children :first

        private

          def dispatch
            emit_singletons
            emit_type
            mutate_body
            return unless children.length.equal?(1)
            emit(first) unless n_splat?(first) || n_kwargs?(first)
          end

          def mutate_body
            children.each_index do |index|
              dup_children = children.dup
              dup_children.delete_at(index)
              emit_type(*dup_children)
              mutate_child(index)
            end
          end

        end # Array
      end # Literal
    end # Node
  end # Mutator
end # Mutant
