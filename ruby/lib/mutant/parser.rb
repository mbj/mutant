# frozen_string_literal: true

module Mutant
  # An AST Parser
  class Parser
    include Adamantium, Equalizer.new

    # Parse source into AST
    #
    # @param [String] source
    #
    # @return [Either<Exception, AST>]
    def self.parse(source)
      Unparser.parse_ast_either(source).fmap do |ast|
        AST.new(
          comment_associations: ::Parser::Source::Comment.associate_by_identity(ast.node, ast.comments),
          node:                 ast.node
        )
      end
    end

    # Initialize object
    #
    # @return [undefined]
    def initialize
      @cache = {}
    end

    # Parse path into AST
    #
    # @param [Pathname] path
    #
    # @return [AST::Node]
    def call(path)
      @cache[path.expand_path] ||= self.class.parse(path.read).from_right
    end
  end # Parser
end # Mutant
