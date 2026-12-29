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

    private_constant(*constants(false))

    class UnknownHook < RuntimeError; end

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

    # Run hooks that return an array
    #
    # @return [Array<Object>]
    #   the elements of all returned arrays
    def collect(name, **payload)
      Hooks.assert_name(name)

      map.fetch(name).flat_map { |block| block.call(**payload) }
    end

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
        [*plugins.map(&method(:load_plugin)), *config.hooks.map(&method(:load_pathname))].reduce(empty, :merge)
      end
    end

    def self.load_plugin(plugin) = Builder.new.tap(&plugin.public_method(:register)).to_hooks
    private_class_method :load_plugin
  end # Hooks
end # Mutant
