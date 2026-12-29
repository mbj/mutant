# frozen_string_literal: true

module Mutant
  # Represent a mutated node with its subject
  class Mutation
    include AbstractType, Adamantium
    include Anima.new(:subject, :node, :source)

    CODE_DELIMITER = "\0"
    CODE_RANGE     = (..4)

    class GenerationError
      include Anima.new(:subject, :node, :unparser_validation)

      MESSAGE = <<~'MESSAGE'
        === Mutation-Generation-Error ===
        This is a mutant internal issue detected by a mutant internal cross check.
        Please report an issue with the details below.

        Subject: %<subject_identification>s.

        Mutation-Source-Diff:
        %<mutation_source_diff>s

        Mutation-Node-Diff:
        %<mutation_node_diff>s

        Unparser-Validation:
        %<unparser_validation>s
      MESSAGE

      def report
        MESSAGE % {
          mutation_source_diff:,
          mutation_node_diff:,
          subject_identification: subject.identification,
          unparser_validation:    unparser_validation.report
        }
      end

    private

      def mutation_source_diff
        mutation = Evil.new(
          subject:,
          node:    nil,
          source:  unparser_validation.original_source.from_right
        )

        mutation.diff.colorized_diff
      end

      def mutation_node_diff
        Unparser::Diff.new(
          subject.node.to_s.lines,
          node.to_s.lines
        ).colorized_diff
      end
    end # GenerationError

    def self.from_node(subject:, node:)
      ast = Unparser::AST.from_node(node:)

      Unparser
        .unparse_validate_ast_either(ast:)
        .lmap { |unparser_validation| GenerationError.new(subject:, node:, unparser_validation:) }
        .fmap { |source| new(node:, source:, subject:) }
    end

    # Mutation identification code
    #
    # @return [String]
    def code = sha1[CODE_RANGE]
    memoize :code

    # Identification string
    #
    # @return [String]
    def identification = "#{self.class::SYMBOL}:#{subject.identification}:#{code}"
    memoize :identification

    # The monkeypatch to insert the mutation
    #
    # @return [String]
    def monkeypatch = Unparser.unparse(subject.context.root(node))
    memoize :monkeypatch

    # Normalized original source
    #
    # @return [String]
    def original_source = subject.source

    # Insert mutated node
    #
    # @param kernel [Kernel]
    #
    # @return [Loader::Result]
    def insert(kernel)
      prepare_subject
      Loader.call(
        binding: TOPLEVEL_BINDING,
        kernel:,
        source:  monkeypatch,
        subject:
      ).fmap do
        subject.post_insert
        nil
      end
    end

    def diff = Unparser::Diff.build(original_source, source)
    memoize :diff

    # Test if tests are supposed to fail on the mutation
    #
    # @return [Boolean]
    def evil? = instance_of?(Evil)

  private

    # Undefining methods such as `initialize` warns, which is not about the mutation
    def prepare_subject
      verbose  = $VERBOSE
      $VERBOSE = nil
      subject.prepare
    ensure
      $VERBOSE = verbose
    end

    def sha1 = Digest::SHA1.hexdigest(subject.identification + CODE_DELIMITER + source)

    # Evil mutation that should case mutations to fail tests
    class Evil < self
      SYMBOL = 'evil'
    end # Evil

    # Neutral mutation that should not cause mutations to fail tests
    class Neutral < self
      SYMBOL = 'neutral'
    end # Neutral

    # Noop mutation, special case of neutral
    class Noop < Neutral
      SYMBOL = 'noop'
    end # Noop

  end # Mutation
end # Mutant
