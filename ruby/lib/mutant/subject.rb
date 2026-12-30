# frozen_string_literal: true

module Mutant
  # Subject of a mutation
  class Subject
    include AbstractType, Adamantium, Enumerable
    include Anima.new(:config, :context, :node)

    # The unparser cannot reproduce the original code
    class GenerationError < RuntimeError; end

    # Mutations for this subject
    #
    # @return [Enumerable<Mutation>]
    # @return [undefined]
    #
    # mutant:disable
    # rubocop:disable Metrics/MethodLength
    def mutations
      mutations = [neutral_mutation]
      discard   = ->(_error) {}
      append    = mutations.public_method(:<<)

      Mutator::Node.mutate(
        attribute_readers:,
        config:            config.mutation,
        node:,
        subject:           self
      ).each do |mutant|
        Mutation::Evil
          .from_node(subject: self, node: wrap_node(mutant))
          .either(discard, append)
      end

      mutations
    end
    memoize :mutations

    # Amount of evil mutations
    #
    # @return [Integer]
    def amount_mutations = mutations.count(&:evil?)

    def inline_disabled?
      config.inline_disable
    end

    # Source path
    #
    # @return [Pathname]
    def source_path = context.source_path

    # Prepare subject for insertion of mutation
    #
    # @return [self]
    def prepare = self

    # Perform post insert cleanup
    #
    # @return [self]
    def post_insert = self

    # Source line range
    #
    # @return [Range<Integer>]
    def source_lines
      expression = node.location.expression
      expression.line..expression.source_buffer.decompose_position(expression.end_pos).first
    end
    memoize :source_lines

    # First source line
    #
    # @return [Integer]
    def source_line = source_lines.begin

    # Identification string
    #
    # @return [String]
    def identification = "#{expression.syntax}:#{source_path}:#{source_line}"
    memoize :identification

    # Source representation of AST
    #
    # @return [String]
    def source = Unparser.unparse(wrap_node(node))
    memoize :source

    # Match expression
    #
    # @return [Expression]
    abstract_method :expression

    # Match expressions
    #
    # @return [Enumerable<Expression>]
    abstract_method :match_expressions

  private

    # Attribute readers of the object that executes the subject
    #
    # @return [#include?]
    abstract_method :attribute_readers

    def neutral_mutation
      Mutation::Neutral
        .from_node(subject: self, node: wrap_node(node))
        .from_right { |error| fail GenerationError, error.unparser_validation.report }
    end

    def wrap_node(node)
      node
    end

  end # Subject
end # Mutant
