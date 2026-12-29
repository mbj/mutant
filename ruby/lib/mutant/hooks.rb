# frozen_string_literal: true

module Mutant
  class Hooks
    include Adamantium, Anima.new(:map)

    DEFAULTS = %i[
      env_infection_post
      env_infection_pre
      mutate_node
      mutation_insert_post
      mutation_insert_pre
      mutation_worker_process_start
      setup_integration_post
      setup_integration_pre
      test_worker_process_start
    ].product([EMPTY_ARRAY]).to_h.transform_values(&:freeze).freeze

    MESSAGE = 'Unknown hook %s'

    MUTATE_NODE_MESSAGE = <<~'MESSAGE'
      A `mutate_node` hook failed: %<reason>s

      Hook:    %<hook>s
      Subject: %<subject>s
      Node:    %<node>s
    MESSAGE

    BACKTRACE_LINES = 20

    private_constant(*constants(false))

    class UnknownHook < RuntimeError; end

    # A `mutate_node` hook raised, or did not return mutations
    class MutateNodeError < RuntimeError; end

    def self.assert_name(name)
      fail UnknownHook, MESSAGE % name.inspect unless DEFAULTS.key?(name)
      self
    end

    def self.empty
      new(map: DEFAULTS)
    end

    def merge(other)
      self.class.new(
        map: other.map.merge(map) { |_key, new, old| (old + new).freeze }.freeze
      )
    end

    def run(name, **payload)
      Hooks.assert_name(name)

      map.fetch(name).each { |block| block.call(**payload) }

      self
    end

    # Mutations that the `mutate_node` hooks generate
    #
    # @param [Parser::AST::Node] node
    # @param [Subject] subject
    #
    # @return [Array<Parser::AST::Node>]
    #
    # @raise [MutateNodeError]
    def mutate_node(node:, subject:)
      map.fetch(__method__).flat_map do |hook|
        call_mutate_node(hook, node:, subject:) do |reason|
          fail MutateNodeError, MUTATE_NODE_MESSAGE % {
            hook:,
            node:    node.inspect,
            reason:,
            subject: subject.identification
          }
        end
      end
    end

    def call_mutate_node(hook, node:, subject:, &)
      mutations = hook.call(node:, subject:)
    rescue ScriptError, StandardError => exception
      yield [
        "it raised #{exception.class}: #{exception}",
        exception.backtrace.first(BACKTRACE_LINES)
      ].join("\n")
    else
      validate_mutations(mutations, node, &)
    end
    private :call_mutate_node

    def validate_mutations(mutations, node)
      case mutations
      in [*, ^node, *]
        yield 'it returned the node itself, which is not a mutation'
      in Array if mutations.all?(::Parser::AST::Node)
        mutations
      else
        yield "it returned #{mutations.inspect} instead of an array of nodes"
      end
    end
    private :validate_mutations

    class Builder
      def initialize = @map = DEFAULTS.transform_values(&:dup)

      def register(name, &block)
        Hooks.assert_name(name)

        @map.fetch(name) << block

        self
      end

      def to_hooks = Hooks.new(map: @map.transform_values(&:freeze).freeze)
    end # Builder

    # rubocop:disable Security/Eval
    def self.load_pathname(pathname)
      hooks = Builder.new

      binding.eval(pathname.read, pathname.to_s)

      hooks.to_hooks
    end
    # rubocop:enable Security/Eval

    # Load the hooks of the plugins, and after them the ones of the hook files
    #
    # @param [Config] config
    # @param [#require] kernel
    #
    # @return [Either<String, Hooks>]
    def self.load_config(config:, kernel:)
      Mutant.traverse(->(name) { Plugin.load(kernel:, name:) }, config.plugins).fmap do |plugins|
        config.hooks.reduce(load_plugins(plugins)) do |current, path|
          current.merge(load_pathname(path))
        end
      end
    end

    def self.load_plugins(plugins)
      builder = Builder.new
      plugins.each { |plugin| plugin.register(builder) }
      builder.to_hooks
    end
    private_class_method :load_plugins
  end # Hooks
end # Mutant
