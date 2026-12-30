# frozen_string_literal: true

module Mutant

  # Generator for mutations
  class Mutator

    # Abstract base class for node mutators
    #
    # rubocop:disable Metrics/ClassLength
    class Node < self
      include AbstractType, Unparser::Constants
      include AST::NamedChildren, AST::NodePredicates, AST::Sexp, AST::Nodes

      include anima.add(:attribute_readers, :config, :local_variables, :subject)

      TAUTOLOGY = ->(_input) { true }

      ABSURD_RECEIVERS = [
        ::Parser::AST::Node.new(:const, [nil, :T]),
        ::Parser::AST::Node.new(:const, [::Parser::AST::Node.new(:cbase), :T])
      ].freeze

      REGISTRY = Registry.new(->(_) { Node::Generic })

      # Lookup and invoke dedicated AST mutator
      #
      # @param attribute_readers [#include?]
      # @param local_variables [AST::LocalVariables]
      # @param node [Parser::AST::Node]
      # @param parent [nil,Mutant::Mutator::Node]
      # @param subject [nil,Mutant::Subject] the subject that hooks receive
      #
      # @return [Set<Parser::AST::Node>]
      # rubocop:disable Metrics/MethodLength
      # rubocop:disable Metrics/ParameterLists
      def self.mutate(
        attribute_readers:,
        config:,
        node:,
        local_variables: AST::LocalVariables.new(node),
        parent: nil,
        subject: nil
      )
        config.ignore_patterns.each do |pattern|
          return Set.new if pattern.match?(node)
        end

        self::REGISTRY.lookup(node.type).call(
          attribute_readers:,
          config:,
          input:             node,
          local_variables:,
          parent:,
          subject:
        ) | config.hooks.mutate_node(node:, subject:)
      end
      # rubocop:enable Metrics/MethodLength
      # rubocop:enable Metrics/ParameterLists

      def self.handle(*types)
        types.each do |type|
          self::REGISTRY.register(type, self)
        end
      end
      private_class_method :handle

      # Helper to define a named child
      #
      # @param [Parser::AST::Node] node
      #
      # @param [Integer] index
      #
      # @return [undefined]
      def self.define_named_child(name, index)
        super

        define_method(:"emit_#{name}_mutations") do |&block|
          mutate_child(index, &block)
        end

        define_method(:"emit_#{name}") do |node|
          emit_child_update(index, node)
        end
      end
      private_class_method :define_named_child

    private

      alias_method :node,     :input
      alias_method :dup_node, :dup_input

      def mutate(node:, parent: nil)
        self.class.mutate(attribute_readers:, config:, local_variables:, node:, parent:, subject:)
      end

      def mutate_child(index, &block)
        block ||= TAUTOLOGY
        mutate(node: children.fetch(index), parent: self).each do |mutation|
          next unless block.call(mutation)
          emit_child_update(index, mutation)
        end
      end

      def delete_child(index)
        dup_children = children.dup
        dup_children.delete_at(index)
        emit_type(*dup_children)
      end

      def emit_child_update(index, node)
        new_children = children.dup
        new_children[index] = node
        emit_children(new_children)
      end

      def emit_type(*children) = emit_children(children)

      def emit_children(children)
        emit(::Parser::AST::Node.new(node.type, children))
      end

      def emit_propagation(node)
        emit(node) unless AST::Types::NOT_STANDALONE.include?(node.type)
      end

      def emit_singletons = emit_nil

      def emit_local_variable(name)
        emit(s(:lvar, name)) if local_variables.include?(node, name)
      end

      def emit_nil
        emit(N_NIL) unless left_op_assignment?
      end

      def parent_node = parent&.node

      def parent_type = parent_node&.type

      # Unparser can only emit an `if` below these nodes when it has both branches
      def flow_modifier_parent? = AST::Types::FLOW_MODIFIER.include?(parent_type)

      def left_op_assignment?
        AST::Types::OP_ASSIGN.include?(parent_type) && parent.node.children.first.equal?(node)
      end

      def children_indices(range)
        range.begin.upto(children.length + range.end)
      end

      def run(mutator)
        mutator.call(
          attribute_readers:,
          config:,
          input:,
          local_variables:,
          parent:            nil,
          subject:
        ).each(&method(:emit))
      end

      # Sorbet requires `T.absurd` in branches it proves to be unreachable, so tests
      # cannot tell whether such a branch exists.
      def unreachable?(node)
        ABSURD_RECEIVERS.any? { |receiver| node.children.take(2).eql?([receiver, :absurd]) }
      end

      def ignore?(node)
        config.ignore_patterns.any? do |pattern|
          pattern.match?(node)
        end
      end

      def contains_lvar_assignment?(node)
        case node.type
        when Unparser::AST::ASSIGN_NODES
          true
        when Unparser::AST::RESET_NODES
          false
        else
          node.children.any? do |child|
            child.instance_of?(::Parser::AST::Node) && contains_lvar_assignment?(child)
          end
        end
      end
    end # Node
    # rubocop:enable Metrics/ClassLength
  end # Mutator
end # Mutant
