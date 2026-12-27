# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      # Mutator for kwargs node
      class Kwargs < self

        handle(:kwargs)

      private

        def dispatch
          emit_argument_presence
          emit_argument_mutations
        end

        def emit_argument_presence
          Util::Array::Presence.call(input: children, parent: nil).each do |children|
            emit_type(*children) unless children.empty?
          end
        end

        def emit_argument_mutations
          children.each_with_index do |child, index|
            mutate(node: child).each do |mutant|
              unless forbid_argument?(mutant)
                emit_child_update(index, mutant)
              end
            end
          end
        end

        def forbid_argument?(node)
          n_pair?(node) && n_self?(node.children.first)
        end
      end # Kwargs
    end # Node
  end # Mutator
end # Mutant
