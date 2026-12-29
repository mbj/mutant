# frozen_string_literal: true

module Mutant
  class Matcher
    class Method
      # Find where a method is defined, including methods that sorbet replaced to
      # check their signature
      class SourceLocation
        include Anima.new(:env, :target_method), Procto

        SORBET_DIRECTORY = File.dirname(T::Private::Methods.method(:signature_for_method).source_location.first)

        private_constant(*constants(false))

        # Location of the definition
        #
        # Nil when sorbet replaced the method and mutant cannot find the original.
        #
        # @return [Array(String, Integer), nil]
        def call
          signature = new_sorbet_signature || filed_sorbet_signature

          if signature
            signature.method.source_location
          elsif replaced_by_sorbet?
            replaced_source_location
          else
            target_method.source_location
          end
        end

      private

        # Sorbet evaluates a signature when it needs it, and returns it only once
        def new_sorbet_signature = T::Private::Methods.maybe_run_sig_block_for_method(target_method)

        # Sorbet files the signature of a method behind prepended wrappers under
        # the outermost one at the time.
        #
        # Never memoize or freeze the signature. Sorbet copies and changes it when
        # the method is called through an alias.
        def filed_sorbet_signature
          method = target_method.owner.instance_method(target_method.name)

          while method
            signature = T::Private::Methods.signature_for_method(method)
            return signature if signature && own_signature?(signature)

            method = method.super_method
          end
        end

        # Aliases have no definition to find
        def replaced_by_sorbet?
          target_method.source_location&.first.to_s.start_with?(SORBET_DIRECTORY) &&
            target_method.original_name.equal?(target_method.name)
        end

        # When several modules share a wrapper, sorbet only files the signature that
        # it evaluated last. The others still exist, as the replaced methods use them.
        def replaced_source_location
          locations = env
            .world
            .object_space
            .each_object(T::Private::Methods::Signature)
            .select { |signature| own_signature?(signature) && signature.method_name.equal?(target_method.name) }
            .to_set { |signature| signature.method.source_location }

          locations.first if locations.length.equal?(1)
        end

        def own_signature?(signature) = signature.owner.equal?(target_method.owner)
      end # SourceLocation

      private_constant :SourceLocation
    end # Method
  end # Matcher
end # Mutant
