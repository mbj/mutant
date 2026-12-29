# frozen_string_literal: true

module Mutant
  module Plugin
    module Rails
      # Replaces methods with a stricter or simpler one
      module Mutations
        REPLACEMENTS = {
          create:            :create!,
          create_or_find_by: :create_or_find_by!,
          destroy:           :destroy!,
          find_by:           :find_by!,
          find_or_create_by: :find_or_create_by!,
          reverse_merge:     :merge,
          save:              :save!,
          update:            :update!
        }.freeze

        def self.call(node)
          case node
          in [:send | :csend, receiver, selector, *arguments] if REPLACEMENTS.key?(selector)
            [node.updated(nil, [receiver, REPLACEMENTS.fetch(selector), *arguments])]
          in [:block_pass, [:sym, selector] => symbol] if REPLACEMENTS.key?(selector)
            [node.updated(nil, [symbol.updated(nil, [REPLACEMENTS.fetch(selector)])])]
          else
            []
          end
        end
      end
    end
  end
end
