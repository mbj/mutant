# frozen_string_literal: true

module Mutant
  class Mutator
    class Node

      # Kwbegin mutator
      class Kwbegin < Generic

        handle(:kwbegin)

      private

        def dispatch
          super
          emit_singletons
        end

        # Ruby parses the statements of `begin` without a node around them
        def emit_children(children)
          super(children.flat_map { |child| n_begin?(child) ? child.children : child })
        end

      end # Kwbegin
    end # Node
  end # Mutator
end # Mutant
