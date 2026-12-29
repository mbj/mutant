# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      # Mutator for if nodes
      class If < self
        FLOW_MODIFIER = %i[return next break].to_set.freeze

        handle(:if)

        children :condition, :if_branch, :else_branch

      private

        def dispatch
          emit_singletons
          mutate_condition
          mutate_if_branch
          mutate_else_branch
        end

        def mutate_condition
          emit_condition_mutations { |node| !n_true?(node) }
          emit_type(N_TRUE,  if_branch, else_branch) unless unreachable_else?
          emit_type(N_FALSE, if_branch, else_branch)
        end

        def mutate_if_branch
          emit_type(condition, else_branch, nil) if else_branch
          return unless if_branch
          emit_if_branch_mutations
          return if unreachable_else?
          emit(if_branch)
          emit_type(condition, if_branch, nil)
        end

        def mutate_else_branch
          return unless else_branch
          emit(else_branch)
          emit_else_branch_mutations unless unreachable_else?
          emit_type(condition, nil, else_branch)
        end

        def unreachable_else? = !else_branch.nil? && unreachable?(else_branch)

        def emit_type(_condition, if_branch, else_branch)
          super unless ternary? && (if_branch.nil? || else_branch.nil?)
        end

        def ternary?
          parent && FLOW_MODIFIER.include?(parent.node.type)
        end

      end # If
    end # Node
  end # Mutator
end # Mutant
