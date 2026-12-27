# frozen_string_literal: true

module Mutant
  class AST
    include Adamantium, Anima.new(
      :node,
      :comment_associations
    )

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
      macros    = view.stack.reverse.take_while { |node| node.type.equal?(:send) }
      statement = macros.last || view.node
      parent    = view.stack.at(-macros.length.succ)

      [view.node, *macros, *signature(parent, statement)].flat_map do |node|
        comment_associations.fetch(node, EMPTY_ARRAY)
      end
    end

    # Line of the statement after a sorbet signature
    #
    # @param [Integer] line
    #
    # @return [Integer]
    #   the line itself, unless a signature with a statement after it starts there
    def signed_line(line)
      on_line(line)
        .select { |view| signature?(view.node) }
        .flat_map { |view| statement_pairs(view.stack.last).select { |previous, _| previous.equal?(view.node) } }
        .map { |_, current| current.location.line }
        .first || line
    end

  private

    def statement_pairs(parent)
      (parent&.type.equal?(:begin) ? parent.children : EMPTY_ARRAY).each_cons(2)
    end

    def signature(parent, statement)
      statement_pairs(parent)
        .select { |previous, current| current.equal?(statement) && signature?(previous) }
        .map(&:first)
    end

    def signature?(node)
      node.type.equal?(:block) && node.children.first.children.at(1).equal?(:sig)
    end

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
end # Mutant
