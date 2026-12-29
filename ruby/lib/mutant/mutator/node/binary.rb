# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      # Mutation emitter to handle binary connectives
      class Binary < self

        INVERSE = {
          and: :or,
          or:  :and
        }.freeze

        # Ruby gives these literals another meaning in a condition, also inside of
        # these nodes
        CONDITION_LITERALS = %i[regexp irange erange].to_set.freeze
        CONDITION_PARENTS  = %i[begin and or].to_set.freeze

        handle(*INVERSE.keys)

        children :left, :right

      private

        def dispatch
          emit_singletons unless left_lvasgn?
          emit_promotions
          emit_operator_swap
          emit_unless if n_or?(node)

          emit_left_mutations do |mutation|
            !(n_irange?(mutation) || n_erange?(mutation)) || !mutation.children.fetch(1).nil?
          end

          emit_right_mutations
        end

        def emit_operator_swap
          emit(s(INVERSE.fetch(node.type), left, right))
        end

        def emit_unless
          return if flow_modifier_parent? || condition_literal?(left)

          emit(s(:if, left, nil, right))
        end

        def condition_literal?(node)
          type = node.type

          CONDITION_LITERALS.include?(type) ||
            (CONDITION_PARENTS.include?(type) && node.children.any?(&method(:condition_literal?)))
        end

        def emit_promotions
          emit(left)
          emit(right) unless left_lvasgn?
        end

        def left_lvasgn?
          n_lvasgn?(left)
        end

      end # Binary
    end # Node
  end # Mutator
end # Mutant
