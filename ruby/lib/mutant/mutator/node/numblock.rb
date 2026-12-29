# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      class Numblock < self
        include PatternPredicate

        PARAMETERS = (1..9).to_h { |number| [:"_#{number}", number] }.freeze

        # Amount of children outside of the scope that these nodes open
        OUTER_CHILDREN = { class: 2, def: 1, defs: 1, module: 1, sclass: 1 }.freeze

        private_constant(*constants(false))

        handle(:numblock)

        children :receiver, :count, :body

      private

        def dispatch
          emit_nil
          emit_receiver_mutations(&method(:n_send?))
          emit_pattern_predicate(receiver, s(:lvar, :_1)) if count.equal?(1)
          emit_numbered_body_mutations
        end

        def emit_numbered_body_mutations
          mutate(node: body, parent: self).each do |mutation|
            count = parameter_numbers(mutation).max

            emit_type(receiver, count, mutation) if count
          end
        end

        def parameter_numbers(node)
          return PARAMETERS.values_at(*node).compact if n_lvar?(node)

          parameter_scope(node)
            .grep(::Parser::AST::Node)
            .flat_map(&method(:parameter_numbers))
        end

        def parameter_scope(node)
          children = node.children

          children.take(OUTER_CHILDREN.fetch(node.type, children.length))
        end
      end # Numblock
    end # Node
  end # Mutator
end # Mutant
