# frozen_string_literal: true

require 'mutant'

module Mutant
  module Plugin
    # Hooks that set up a Rails application, isolate its databases and mutate its persistence methods
    module Rails
      require 'mutant/plugin/rails/databases'
      require 'mutant/plugin/rails/mutations'

      # Register the hooks
      #
      # @param [Hooks::Builder] hooks
      #
      # @return [undefined]
      def self.register(hooks)
        hooks.register(:env_infection_pre)             { setup_environment }
        hooks.register(:env_infection_post)            { load_application }
        hooks.register(:mutate_node)                   { |node:, **| Mutations.call(node) }
        hooks.register(:setup_integration_post)        { Databases.prepare }
        hooks.register(:test_worker_process_start)     { |index:| Databases.isolate(index) }
        hooks.register(:mutation_worker_process_start) { |index:| Databases.isolate(index) }
      end

      # Mutant sets the environment variables of its configuration afterwards, so they take precedence
      def self.setup_environment
        ENV['RAILS_ENV'] = 'test'

        # On macOS, libpq crashes when it looks for Kerberos credentials in a forked process
        ENV['PGGSSENCMODE'] ||= 'disable' if RUBY_PLATFORM.include?('darwin')
      end
      private_class_method :setup_environment

      def self.load_application
        require File.expand_path('config/environment')

        ::Rails.application.eager_load!
      end
      private_class_method :load_application
    end
  end
end
