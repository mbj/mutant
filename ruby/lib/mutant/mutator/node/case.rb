# frozen_string_literal: true

module Mutant
  class Mutator
    class Node

      # Mutator for case nodes
      class Case < self

        handle(:case)

        children :condition

      private

        def dispatch
          emit_singletons
          emit_condition_mutations if condition
          emit_when_mutations
          emit_else_mutations
        end

        def emit_when_mutations
          indices = children.each_index.drop(1).take(children.length - 2)
          one = indices.length.equal?(1)
          indices.each do |index|
            mutate_child(index)
            delete_child(index) unless one
          end
        end

        def emit_else_mutations
          else_index = children.length - 1
          else_branch = children.fetch(else_index)
          return if else_branch.nil? || unreachable?(else_branch)
          mutate_child(else_index)
          emit_child_update(else_index, nil)
        end

      end # Case
    end # Node
  end # Mutator
end # Mutant
