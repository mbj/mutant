# frozen_string_literal: true

module Mutant
  module Repository
    # Diff index between HEAD and a tree reference
    class Diff
      include Adamantium, Anima.new(:world, :to)

      FORMAT = /\A:\d{6} \d{6} ([a-f\d]{40}) [a-f\d]{40} [ACDMRTUX]\t(.*)\n\z/

      GIT_FAILURE = 'Failed to find the changes to select subjects by: %s'

      SHALLOW_CLONE_HINT = <<~'MESSAGE'

        This repository is a shallow clone, so it may not contain the revision.
        Many CI systems only fetch the latest commit. Configure yours to fetch more, see:
        https://github.com/mbj/mutant/blob/main/docs/incremental.md#continuous-integration
      MESSAGE

      private_constant(*constants(false))

      class Error < RuntimeError; end

      # Verify git can compute the diff
      #
      # @return [Either<String, self>]
      def verify = touched_paths.fmap { self }

      # Test if diff changes file at line range
      #
      # @param [Pathname] path
      # @param [Range<Integer>] line_range
      #
      # @return [Boolean]
      #
      # @raise [RepositoryError]
      #   when git command failed
      def touches?(path, line_range)
        touched_path(path) { return false }
          .touches?(line_range)
      end

      # Lines of a file with changed code
      #
      # @param [Pathname] path
      #
      # @return [Array<Numeric>]
      def changed_code_lines(path)
        touched_path(path) { return EMPTY_ARRAY }.changed_code_lines
      end

      def touches_path?(path)
        touched_path(path) { return false }

        true
      end

    private

      def repository_root
        capture(%w[git rev-parse --show-toplevel])
          .fmap { |status| world.pathname.new(status.stdout.chomp) }
      end

      def capture(command)
        world
          .capture_command(command)
          .lmap { |status| GIT_FAILURE % status.stderr }
      end

      def shallow_clone?
        capture(%w[git rev-parse --is-shallow-repository]).either(
          ->(_message) {},
          ->(status) { status.stdout.eql?("true\n") }
        )
      end

      def touched_path(path, &)
        touched_paths.from_right { |message| fail Error, message }.fetch(path, &)
      end

      def touched_paths = repository_root.bind(&method(:diff_index))
      memoize :touched_paths

      def diff_index(root)
        capture(%W[git diff-index #{to}])
          .lmap { |message| shallow_clone? ? message + SHALLOW_CLONE_HINT : message }
          .bind do |status|
            Mutant
              .traverse(->(line) { parse_line(root, line) }, status.stdout.lines)
              .fmap do |paths|
                paths.to_h { |path| [path.path, path] }
              end
          end
      end

      # rubocop:disable Metrics/MethodLength
      def parse_line(root, line)
        match = FORMAT.match(line)

        if match
          blob, path = match.captures

          Either::Right.new(
            Path.new(
              blob:,
              path:  root.join(path),
              to:,
              world:
            )
          )
        else
          Either::Left.new("Invalid git diff-index line: #{line}")
        end
      end
      # rubocop:enable Metrics/MethodLength

      # Path touched by a diff
      class Path
        include Adamantium, Anima.new(:blob, :world, :to, :path)

        DECIMAL = /(?:0|[1-9]\d*)/
        REGEXP  = /\A@@ -(#{DECIMAL})(?:,(#{DECIMAL}))? \+(#{DECIMAL})(?:,(#{DECIMAL}))? @@/

        private_constant(*constants(false))

        # Test if diff path changes the code of the methods at a line range
        #
        # Changed lines can leave the code as it is, for example by formatting it
        # or by editing a comment.
        #
        # @param [Range<Integer>] range
        #
        # @return [Boolean]
        def touches?(line_range)
          changed_ranges.any? do |range|
            Range.overlap?(range, line_range)
          end && !same_code?(line_range.begin)
        end

        # Lines with changed code
        #
        # @return [Array<Numeric>]
        def changed_code_lines = Ranges.code_lines(unified_diff)

      private

        def changed_ranges = Ranges.parse(unified_diff, path)
        memoize :changed_ranges

        # Uses the plumbing command, as the output of `git diff` depends on the
        # git configuration of the user, such as external diff tools and colors.
        def unified_diff
          world
            .capture_command(%W[git diff-index --unified=0 #{to} -- #{path}])
            .from_right
            .stdout
        end
        memoize :unified_diff

        # Unless mutant can read and parse the old file, the code counts as changed
        def same_code?(line)
          old_ast.either(
            ->(_error) {},
            ->(old) { ast.same_methods?(old, line) }
          )
        end

        def ast = Parser.new.call(path)
        memoize :ast

        def old_ast
          world
            .capture_command(%W[git cat-file blob #{blob}])
            .bind { |status| Parser.parse(String.new(status.stdout, encoding: Encoding::UTF_8)) }
        end
        memoize :old_ast
      end # Path
    end # Diff
  end # Repository
end # Mutant
