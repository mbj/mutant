# frozen_string_literal: true

module Mutant
  # rubocop:disable Metrics/ClassLength
  class AST
    include Adamantium, Anima.new(
      :node,
      :comment_associations
    )

    BLOCK_TYPES  = %i[block class def defs module].freeze
    METHOD_TYPES = %i[def defs].freeze
    SCOPE_TYPES  = %i[class module sclass].freeze

    private_constant(*constants(false))

    class View
      include Adamantium, Anima.new(:node, :stack)
    end

    def on_line(line)
      line_map.fetch(line, EMPTY_HASH).map do |node, stack|
        View.new(node:, stack:)
      end
    end

    # Comments on a method definition
    #
    # These include the comments on the macros it is an argument of, such as
    # `private def foo`, and on the sorbet signature before it.
    #
    # @param [View] view
    #
    # @return [Array<::Parser::Source::Comment>]
    def comments(view)
      commented_nodes(view).flat_map { |node| comment_associations.fetch(node, EMPTY_ARRAY) }
    end

    # Lines of the methods that comments before a line of code apply to
    #
    # @param [Integer] line
    #
    # @return [Array<Integer>]
    #   the line itself when there is no such method
    def method_lines(line)
      commented_method_lines.fetch(line) { [line] }
    end

    # Lines of the blocks and definitions around a line
    #
    # @param [Numeric] line
    #
    # @return [Array<Range<Integer>>]
    #   from the innermost to the outermost
    def enclosing_lines(line)
      block_lines.select { |range| range.cover?(line) }.sort_by(&:size)
    end

    # Test if the methods defined on a line have the same code in another AST
    #
    # This ignores formatting, comments, and the position in the file. It includes
    # the code around a method on the same lines, such as `private def foo`, and
    # the disable directive.
    #
    # @param [AST] other
    # @param [Integer] line
    #
    # @return [Boolean]
    def same_methods?(other, line)
      identities = method_views(line).map(&method(:method_identity))

      identities.any? && identities.all? do |identity|
        definitions.fetch(identity).eql?(other.definitions[identity])
      end
    end

    # Position after the last line of the endless methods defined on a line
    #
    # These have no `end`, so removing their last line changes nothing between
    # the lines that are left. The bodies of their heredocs follow the method.
    #
    # @param [Integer] line
    #
    # @return [Float, nil]
    def endless_method_end(line)
      last_line = method_views(line)
        .reject { |view| view.node.location.end }
        .flat_map { |view| last_lines(view.node) }
        .max

      last_line + 0.5 if last_line
    end

    # Definitions of each method, in the order of the source
    #
    # @return [Hash{Array => Array}]
    def definitions
      line_map
        .each_key
        .flat_map(&method(:method_views))
        .group_by(&method(:method_identity))
        .transform_values { |views| views.map(&method(:method_definition)) }
    end
    memoize :definitions

  private

    def method_views(line)
      on_line(line).select { |view| METHOD_TYPES.include?(view.node.type) }
    end

    # The enclosing scopes, and the receiver and name of the method
    def method_identity(view)
      node   = view.node
      scopes = view.stack.select { |parent| SCOPE_TYPES.include?(parent.type) }

      [scopes.map { |scope| [scope.type, scope.children.first] }, node.children[..-3]]
    end

    def method_definition(view)
      [
        [*view.stack, view.node].detect { |node| lines(node).eql?(lines(view.node)) },
        Subject::Config.parse(comments: comments(view), mutation: nil)
      ]
    end

    def lines(node)
      location = node.location

      [location.line, location.last_line]
    end

    def last_lines(node)
      location = node.location
      heredoc  = location.heredoc_end.last_line if location.instance_of?(::Parser::Source::Map::Heredoc)

      [
        *heredoc,
        *location.expression&.last_line,
        *node.children.grep(::Parser::AST::Node).flat_map(&method(:last_lines))
      ]
    end

    def commented_nodes(view)
      macros    = view.stack.reverse.take_while { |node| node.type.equal?(:send) }
      statement = macros.last || view.node
      parent    = view.stack.at(-macros.length.succ)

      [view.node, *macros, *signature(parent, statement)]
    end

    def commented_method_lines
      line_map.each_key.with_object({}) do |method_line, lines|
        method_views(method_line).each do |view|
          commented_nodes(view).map { |node| node.location.line }.uniq.each do |line|
            (lines[line] ||= []) << method_line
          end
        end
      end
    end
    memoize :commented_method_lines

    def signature(parent, statement)
      siblings = parent&.type.equal?(:begin) ? parent.children : EMPTY_ARRAY

      siblings
        .each_cons(2)
        .select { |previous, current| current.equal?(statement) && signature?(previous) }
        .map(&:first)
    end

    def signature?(node)
      node.type.equal?(:block) && node.children.first.children.at(1).equal?(:sig)
    end

    def block_lines
      line_map.each_value.flat_map do |entries|
        entries.filter_map do |node, _stack|
          first, last = lines(node)
          first..last if BLOCK_TYPES.include?(node.type)
        end
      end
    end
    memoize :block_lines

    def line_map
      line_map = {}

      walk_path(node, []) do |node, stack|
        expression = node.location.expression || next
        (line_map[expression.line] ||= []) << [node, stack]
      end

      line_map
    end
    memoize :line_map

    def walk_path(node, stack, &block)
      block.call(node, stack)
      stack = [*stack, node]
      node.children.grep(::Parser::AST::Node) do |child|
        walk_path(child, stack, &block)
      end
    end
  end # AST
  # rubocop:enable Metrics/ClassLength
end # Mutant
