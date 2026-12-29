# frozen_string_literal: true

module Mutant
  module CLI
    class Command
      class Environment < self
        SUBCOMMANDS = [Environment::Subject, Environment::Show, Environment::IRB, Environment::Test, Environment::Verify].freeze
      end # Environment

      class Root < self
        NAME              = 'mutant'
        SHORT_DESCRIPTION = 'mutation testing engine main command'
        SUBCOMMANDS       = [Environment::Run, Environment::Test::Run::Root, Environment, Session, Util].freeze
      end # Root
    end # Command
  end # CLI
end # Mutant
