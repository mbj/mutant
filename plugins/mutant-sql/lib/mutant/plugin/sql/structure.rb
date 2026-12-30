# frozen_string_literal: true

module Mutant
  module Plugin
    module Sql
      # The parts of a parse tree that decide what the query means
      #
      # Two texts of the same query have the same structure, also if their
      # whitespace and redundant parentheses differ.
      module Structure
        POSITION = /location\z|\Astmt_len\z|list_(?:start|end)\z/

        private_constant(*constants(false))

        # Test if +sql+ is a text of the +parsed+ query
        #
        # @param [String] sql
        # @param [PgQuery::ParserResult] parsed
        #
        # @return [Boolean]
        def self.match?(sql, parsed)
          Either
            .wrap_error(PgQuery::ParseError) { PgQuery.parse(sql) }
            .fmap { |other| normalize(other.tree.to_h).eql?(normalize(parsed.tree.to_h)) }
            .from_right { false }
        end

        def self.normalize(value)
          case value
          when Hash  then value.except(*value.keys.grep(POSITION)).to_h { |key, child| [key, field(key, child)] }
          when Array then value.map(&method(:normalize))
          else value
          end
        end
        private_class_method :normalize

        def self.field(key, value)
          case key
          when :bool_expr        then merge_nested(normalize(value))
          when :multi_assign_ref then normalize(without_repeated_source(value))
          else normalize(value)
          end
        end
        private_class_method :field

        # The parser reads `(a AND b) AND c` as `a AND b AND c`
        def self.merge_nested(node)
          return node if node.fetch(:boolop).equal?(:NOT_EXPR)

          args = node.fetch(:args).flat_map do |arg|
            nested = arg[:bool_expr]
            nested && nested.fetch(:boolop).equal?(node.fetch(:boolop)) ? nested.fetch(:args) : [arg]
          end

          node.merge(args:)
        end
        private_class_method :merge_nested

        # `SET (a, b) = (SELECT c, d)` holds the subquery for each column
        def self.without_repeated_source(node)
          node.fetch(:colno).equal?(1) ? node : node.except(:source)
        end
        private_class_method :without_repeated_source
      end
    end
  end
end
