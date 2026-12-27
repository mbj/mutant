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

  private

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
