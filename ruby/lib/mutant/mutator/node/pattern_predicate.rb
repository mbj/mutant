# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      # Mutates `all? { |element| element == value }` to `all?(value)`
      module PatternPredicate
        SELECTORS = %i[all? any? none? one?].to_set.freeze

        private_constant(*constants(false))

      private

        def emit_pattern_predicate(call, element)
          return unless body && n_send?(body) && pattern_predicate?(call)

          left, selector, right = *body

          return unless selector.equal?(:==)

          pattern = { left => right, right => left }[element]

          emit(call.append(pattern)) if pattern && !references?(pattern, element)
        end

        def pattern_predicate?(call)
          _receiver, selector, *arguments = *call

          SELECTORS.include?(selector) && arguments.empty?
        end

        def references?(node, element)
          node.eql?(element) || node.children.grep(::Parser::AST::Node).any? { |child| references?(child, element) }
        end
      end # PatternPredicate
    end # Node
  end # Mutator
end # Mutant
