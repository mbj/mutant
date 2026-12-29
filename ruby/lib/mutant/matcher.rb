# frozen_string_literal: true

module Mutant
  # Abstract matcher to find subjects to mutate
  class Matcher
    include Adamantium, AbstractType

    # Call matcher
    #
    # @param [Env] env
    #
    # @return [Enumerable<Subject>]
    #
    abstract_method :call

    # Turn config into matcher
    #
    # @param [Env] env
    #
    # @return [Matcher]
    def self.expand(env:)
      matcher_config = env.config.matcher

      Filter.new(
        matcher:   Chain.new(matchers: matcher_config.subjects.map { |subject| subject.matcher(env:) }),
        predicate: method(:allowed_subject?).curry.call(matcher_config)
      )
    end

    # Test if alive mutations are expected in the subject
    #
    # @param [Config] config
    # @param [Subject] subject
    #
    # @return [Boolean]
    def self.pending_subject?(config, subject) = matches?(config.pending, subject)

    # Test if an expression for only this subject expects its alive mutations
    #
    # @param [Config] config
    # @param [Subject] subject
    #
    # @return [Boolean]
    def self.exactly_pending_subject?(config, subject) = config.pending.include?(subject.expression)

    def self.allowed_subject?(config, subject)
      select_subject?(config, subject) && !matches?(config.ignore, subject) && !subject.inline_disabled?
    end
    private_class_method :allowed_subject?

    def self.select_subject?(config, subject)
      config.diffs.empty? || config.diffs.any? do |diff|
        diff.touches?(subject.source_path, subject.source_lines)
      end
    end
    private_class_method :select_subject?

    def self.matches?(expressions, subject)
      expressions.any? { |expression| expression.prefix?(subject.expression) }
    end
    private_class_method :matches?
  end # Matcher
end # Mutant
