# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      # Mutator for ensure nodes
      class Ensure < self

        IMPLICIT_PARAMETERS =
          [:it, *(1..9).map { |number| :"_#{number}" }]
            .to_set { |name| ::Parser::AST::Node.new(:lvar, [name]) }
            .freeze

        JUMPS     = %i[break next redo retry return].to_set.freeze
        SEQUENCES = %i[and begin case case_match in_pattern kwbegin or resbody rescue when].to_set.freeze

        private_constant(*constants(false))

        handle(:ensure)

        children :body, :ensure_body

      private

        def dispatch
          emit(body) if body
          emit_body_mutations if body
          emit_ensure_body_mutations if ensure_body
          emit_tap if body && ensure_body
        end

        def emit_tap
          return if void?(body) || contains_lvar_assignment?(ensure_body) || implicit_parameter?(ensure_body)

          receiver = n_rescue?(body) ? s(:kwbegin, body) : body

          emit(s(:block, s(:send, receiver, :tap), s(:args), ensure_body))
        end

        # Ruby rejects a receiver that never has a value
        def void?(node)
          return true if JUMPS.include?(node.type)
          return node.children.drop(1).all? { |child| child && void?(child) } if n_if?(node)

          SEQUENCES.include?(node.type) && child_nodes(node).any?(&method(:void?))
        end

        # The block would have a parameter of the same name
        def implicit_parameter?(node)
          IMPLICIT_PARAMETERS.include?(node) || child_nodes(node).any?(&method(:implicit_parameter?))
        end

        def child_nodes(node) = node.children.grep(::Parser::AST::Node)

      end # Ensure
    end # Node
  end # Mutator
end # Mutant
