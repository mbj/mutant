# frozen_string_literal: true

module Mutant
  class Mutator
    class Node
      class Literal < self
        # Mutator for regexp literals
        class Regex < self

          handle(:regexp)

          # No input can ever be matched with this
          NULL_REGEXP_SOURCE = 'nomatch\A'

        private

          def options
            children.last
          end

          def dispatch
            mutate_body
            emit_singletons unless parent_node
            children.each_with_index do |child, index|
              mutate_child(index) unless n_str?(child)
            end
            emit_type(options)
            emit_type(s(:str, NULL_REGEXP_SOURCE), options)
          end

          def mutate_body
            string = Regexp.regexp_body(input)

            return unless string

            Regexp
              .mutate(::Regexp::Parser.parse(string, options: parser_options))
              .each(&method(:emit_regexp_body))
          end

          # Of the regexp options only `x` changes how the source is read
          def parser_options
            ::Regexp::EXTENDED if options.children.include?(:x)
          end

          # The parser emits one `str` node per line of the regexp body
          def emit_regexp_body(expression)
            emit_type(*expression.to_str.lines.map { |line| s(:str, line) }, options)
          end
        end # Regexp
      end # Literal
    end # Node
  end # Mutator
end # Mutant
