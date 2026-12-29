# frozen_string_literal: true

module Mutant
  class AST
    # rubocop:disable Metrics/ClassLength
    # rubocop:disable Metrics/MethodLength
    class Pattern
      class Parser
        VALUE_PARSERS = {
          group_start: :parse_attribute_group,
          string:      :parse_attribute_value
        }.freeze

        private_constant(*constants(false))

        def initialize(tokens)
          @tokens        = tokens
          @next_position = 0
        end

        def self.call(tokens)
          new(tokens).__send__(:run)
        end

      private

        def error?
          instance_variable_defined?(:@error)
        end

        def run
          node = catch(:abort) do
            parse_node.tap do
              if next?
                token = peek
                error(
                  message: "Unexpected token: #{token.type}",
                  token:
                )
              end
            end
          end

          if error?
            Either::Left.new(@error)
          else
            Either::Right.new(node)
          end
        end

        def parse_node
          structure = parse_node_type

          Node.new(type: structure.type, **parse_properties(structure))
        end

        def parse_properties(structure)
          properties = {}

          if optional(:properties_start)
            parse_property(structure, properties) until optional(:properties_end)
          end

          properties
        end

        def parse_property(structure, properties)
          token = expect(:string)
          name  = token.value.to_sym
          type  = property_type(structure, name) || error(
            message: "Node: #{structure.type} has no property named: #{name}",
            token:
          )

          expect(:eq)
          properties[type] = __send__(:"parse_#{type}", name)
        end

        def property_type(structure, name)
          if structure.maybe_attribute(name)
            :attribute
          elsif structure.maybe_descendant(name)
            :descendant
          elsif structure.maybe_variable_descendants(name)
            :variable
          end
        end

        def parse_attribute(name)
          Node::Attribute.new(
            name:,
            value: parse_value
          )
        end

        def parse_value
          token = peek

          parser = VALUE_PARSERS.fetch(token.type) do
            error(
              message: "Expected one of: #{VALUE_PARSERS.keys.join(',')} but got: #{token.type}",
              token:
            )
          end

          __send__(parser)
        end

        def parse_descendant(name)
          Node::Descendant.new(
            name:,
            pattern: parse_node
          )
        end

        def parse_variable(name)
          Node::Variable.new(
            name:,
            pattern: parse_node
          )
        end

        def parse_attribute_group
          expect(:group_start)

          values = []

          loop do
            values << parse_attribute_value
            break unless optional(:delimiter)
          end

          expect(:group_end)

          Node::Attribute::Value::Group.new(values:)
        end

        def parse_attribute_value
          Node::Attribute::Value::Single.new(value: expect(:string).value.to_sym)
        end

        def error(message:, token: nil)
          @error =
            if token
              "#{message}\n#{token.display_location}"
            else
              message
            end

          throw(:abort)
        end

        def optional(type)
          token = peek

          return unless token&.type.equal?(type)

          advance_position
        end

        def parse_node_type
          token = expect(:string)

          type = token.value.to_sym

          Structure::ALL.fetch(type) do
            error(token:, message: "Expected valid node type got: #{type}")
          end
        end

        def expect(type)
          token = peek

          unless token
            error(message: "Expected token of type: #{type}, but got no token at all")
          end

          if token.type.eql?(type)
            advance_position
            token
          else
            error(
              token:,
              message: "Expected token type: #{type} but got: #{token.type}"
            )
          end
        end

        def peek
          @tokens.at(@next_position)
        end

        def advance_position
          @next_position += 1
        end

        def next?
          @next_position < @tokens.length
        end
      end
    end # Pattern
    # rubocop:enable Metrics/ClassLength
    # rubocop:enable Metrics/MethodLength
  end # AST
end # Mutant
