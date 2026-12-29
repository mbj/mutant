# frozen_string_literal: true

module Mutant
  class AST
    # Local variables visible at the nodes of a tree
    #
    # A variable is visible after its assignment, in the order Ruby evaluates the
    # code. This excludes the value assigned to it, where reading it returns nil.
    class LocalVariables
      include Unparser::Constants

      VALUE_LAST = %i[and_asgn masgn op_asgn or_asgn until_post while_post].to_set.freeze

      private_constant(*constants(false))

      # Initialize object
      #
      # @param [Parser::AST::Node] root
      #
      # @return [undefined]
      def initialize(root)
        @names = {}.compare_by_identity

        visit(root, Set.new)
      end

      # Test if a local variable is visible at a node
      #
      # @param [Parser::AST::Node] node
      # @param [Symbol] name
      #
      # @return [Boolean]
      def include?(node, name)
        @names.fetch(node, EMPTY_ARRAY).include?(name)
      end

    private

      # Returns the names visible after the node
      #
      # rubocop:disable Metrics/MethodLength
      def visit(node, names)
        @names[node] = names
        children     = node.children.grep(::Parser::AST::Node)

        case node.type
        when Unparser::AST::RESET_NODES
          visit_all(children, Set.new)
          names
        when Unparser::AST::INHERIT_NODES
          visit_block(children, names)
        when Unparser::AST::ASSIGN_NODES
          visit_all(children, names) | [node.children.first]
        when VALUE_LAST
          visit_all(children.reverse, names)
        else
          visit_all(children, names)
        end
      end
      # rubocop:enable Metrics/MethodLength

      def visit_block(children, names)
        call, *rest = children

        visit(call, names).tap { |visible| visit_all(rest, visible) }
      end

      def visit_all(nodes, names)
        nodes.reduce(names) { |visible, node| visit(node, visible) }
      end
    end # LocalVariables
  end # AST
end # Mutant
