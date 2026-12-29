# frozen_string_literal: true

module Mutant
  # Namespace for plugins, which are gems that register hooks
  #
  # The gem `mutant-foo` provides the plugin `foo`. Its file `mutant/plugin/foo` defines
  # `Mutant::Plugin::Foo`, with a method `register` that receives a `Hooks::Builder`.
  module Plugin
    LOAD_MESSAGE = <<~'MESSAGE'
      Unable to load plugin mutant-%<name>s:
      %<exception>s
      You may have to install the gem mutant-%<name>s!
    MESSAGE

    CONST_MESSAGE = <<~'MESSAGE'
      Unable to load plugin mutant-%<name>s:
      %<exception>s
      This is a bug in the plugin you have to report.
      The plugin is supposed to define %<constant_name>s!
    MESSAGE

    private_constant(*constants(false))

    # Load a plugin
    #
    # @param [#require] kernel
    # @param [String] name
    #
    # @return [Either<String, #register>]
    def self.load(kernel:, name:)
      Either
        .wrap_error(LoadError) { kernel.require("mutant/plugin/#{name}") }
        .lmap { |exception| LOAD_MESSAGE % { exception: exception.inspect, name: } }
        .bind { find(name) }
    end

    def self.find(name)
      constant_name = name.split(/[-_]/).map(&:capitalize).join

      Either.wrap_error(NameError) { const_get(constant_name, false) }.lmap do |exception|
        CONST_MESSAGE % { constant_name: "#{self}::#{constant_name}", exception: exception.inspect, name: }
      end
    end
    private_class_method :find
  end # Plugin
end # Mutant
