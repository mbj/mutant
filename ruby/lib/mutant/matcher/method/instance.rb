# frozen_string_literal: true

module Mutant
  class Matcher
    class Method
      # Matcher for instance methods
      class Instance < self

        # Dispatching builder, detects memoizable case
        #
        # @param [Scope] scope
        # @param [UnboundMethod] method
        #
        # @return [Matcher::Method::Instance]
        def self.new(scope:, target_method:)
          super(
            evaluator:     memoized_method?(scope, target_method.name) ? Evaluator::Memoized : Evaluator,
            scope:,
            target_method:
          )
        end

        TARGET_MEMOIZER = ::Mutant::Adamantium

        private_constant(*constants(false))

        def self.memoized_method?(scope, method_name)
          scope.raw < TARGET_MEMOIZER && scope.raw.memoized?(method_name)
        end
        private_class_method :memoized_method?

        # Instance method specific evaluator
        class Evaluator < Evaluator
          MATCH_NODE_TYPE = :def
          NAME_INDEX      = 0
          SUBJECT_CLASS   = Subject::Method::Instance

        private

          def subject_class
            module_function? ? Subject::Method::Instance::ModuleFunction : super
          end

          # Test if method was exposed via module_function
          #
          # module_function makes the instance method private and copies it
          # onto the singleton class, where it keeps the source location. The copy
          # of a method with a sorbet signature can be the original, or the one that
          # sorbet replaces it with.
          #
          # Both sides ignore ancestors, so prepended wrappers do not hide the copy.
          def module_function?
            singleton = scope.raw.singleton_class

            visibility.equal?(:private) &&
              singleton.public_method_defined?(method_name, false) &&
              [source_location, target_method.source_location].include?(
                Method.own_method(singleton.instance_method(method_name), singleton).source_location
              )
          end

          def match?(node)
            node.children.fetch(NAME_INDEX).equal?(method_name)
          end

          # Ignore ancestors, as a prepended wrapper can have a different visibility
          def visibility
            if scope.raw.private_method_defined?(method_name, false)
              :private
            elsif scope.raw.protected_method_defined?(method_name, false)
              :protected
            else
              :public
            end
          end

          # Evaluator specialized for memoized instance methods
          class Memoized < self
            SUBJECT_CLASS = Subject::Method::Instance::Memoized

          private

            def source_location
              scope
                .raw
                .unmemoized_instance_method(method_name)
                .source_location
            end

          end # Memoized
        end # Evaluator

        private_constant(*constants(false))
      end # Instance
    end # Method
  end # Matcher
end # Mutant
