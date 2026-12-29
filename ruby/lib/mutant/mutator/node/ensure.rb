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

        # The unparser does not add the parentheses that these need as a receiver
        PARENTHESIZED = %i[
          alias
          and
          and_asgn
          casgn
          cvasgn
          erange
          gvasgn
          indexasgn
          irange
          ivasgn
          lvasgn
          masgn
          match_pattern_p
          match_with_lvasgn
          op_asgn
          or
          or_asgn
          undef
          until_post
          while_post
        ].to_set.freeze

        VALUELESS = %i[break match_pattern next redo retry return].to_set.freeze
        SEQUENCES = %i[begin kwbegin].to_set.freeze

        FIRST = ->(children) { children.take(1) }
        LAST  = ->(children) { children.last(1) }
        REST  = ->(children) { children.drop(1) }

        # The children that can be the value of a node
        VALUES = {
          and:        FIRST,
          case:       REST,
          case_match: REST,
          ensure:     FIRST,
          if:         REST,
          in_pattern: LAST,
          or:         FIRST,
          resbody:    LAST,
          rescue:     ->((body, *handlers, otherwise)) { [*handlers, otherwise || body] },
          when:       LAST
        }.freeze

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
          return if void?(body) || declares_variable?(ensure_body) || implicit_parameter?(ensure_body)

          emit(s(:block, s(:send, tap_receiver, :tap), s(:args), ensure_body))
        end

        def tap_receiver
          return s(:kwbegin, body) if n_rescue?(body)

          parenthesize?(body) ? s(:begin, body) : body
        end

        def parenthesize?(node)
          return true if PARENTHESIZED.include?(node.type)
          return false unless n_send?(node) || n_csend?(node)

          meta = AST::Meta::Send.new(node:)

          # As in `not(foo && bar)`
          meta.selector.equal?(:!) || meta.attribute_assignment?
        end

        # The variables of a block in the cleanup are not visible after it anyway
        def declares_variable?(node)
          return declares_variable?(node.children.first) if n_block?(node)
          return false if Unparser::AST::RESET_NODES.include?(node.type)

          Unparser::AST::ASSIGN_NODES.include?(node.type) || child_nodes(node).any?(&method(:declares_variable?))
        end

        # Ruby rejects a receiver that never has a value
        def void?(node)
          return true if VALUELESS.include?(node.type)
          return child_nodes(node).any?(&method(:void?)) if SEQUENCES.include?(node.type)

          VALUES.fetch(node.type) { return false }.call(node.children).all? { |value| value && void?(value) }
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
