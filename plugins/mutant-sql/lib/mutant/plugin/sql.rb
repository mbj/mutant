# frozen_string_literal: true

require 'mutant'
require 'pg_query'

module Mutant
  module Plugin
    # A hook that mutates the SQL in heredocs
    module Sql
      require 'mutant/plugin/sql/heredoc'
      require 'mutant/plugin/sql/query'
      require 'mutant/plugin/sql/structure'

      # Register the hook
      #
      # @param [Hooks::Builder] hooks
      #
      # @return [undefined]
      def self.register(hooks)
        hooks.register(:mutate_node) { |node:, **| Heredoc.call(node) }
      end
    end
  end
end
