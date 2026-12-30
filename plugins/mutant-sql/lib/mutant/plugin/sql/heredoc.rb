# frozen_string_literal: true

module Mutant
  module Plugin
    module Sql
      # Mutates heredocs tagged `SQL` that do not interpolate Ruby
      #
      # A body of one line parses to a `str` node, one of several lines to a
      # `dstr` node with a `str` child per line. The mutations are `str` nodes,
      # because the deparser emits the query on one line.
      module Heredoc
        TAG = /\A<<[~-]?["']?SQL\b/i

        def self.call(node)
          return [] unless sql?(node)

          body = body(node) or return []

          ['', *Query.mutate(body)].map { |sql| ::Parser::AST::Node.new(:str, [sql]) }
        end

        def self.sql?(node)
          location = node.location

          location.instance_of?(::Parser::Source::Map::Heredoc) && TAG.match?(location.expression.source)
        end
        private_class_method :sql?

        def self.body(node)
          case node
          in [:str, body]
            body
          in [:dstr, *lines] if lines.all? { |line| line.type.equal?(:str) }
            lines.flat_map(&:children).join
          else
            nil
          end
        end
        private_class_method :body
      end
    end
  end
end
