# frozen_string_literal: true

module Mutant
  module Repository
    class Diff
      module Ranges
        DECIMAL = /(?:0|[1-9]\d*)/
        REGEXP  = /\A@@ -#{DECIMAL}(?:,#{DECIMAL})? \+(#{DECIMAL})(?:,(#{DECIMAL}))? @@/

        REMOVED_REGEXP         = /\A-/
        REMOVED_COMMENT_REGEXP = /\A-\s*(?:#(?!\{)|\z)/
        REMOVED_DISABLE_REGEXP = /\A-\s*#(?:.*\s)?mutant:disable\s/
        COMMENT_REGEXP         = /\A\s*(?:#|\z)/
        ADDED_REGEXP           = /\A\+/
        ADDED_COMMENT_REGEXP   = /\A\+\s*(?:#(?!\{)|\z)/

        private_constant(*constants(false))

        # Parse a unified diff into ranges of lines in the new file
        #
        # Git reports removed lines as an empty range after the line before them.
        # These become the point halfway to the next line, which only overlaps
        # line ranges that contain both of these lines.
        #
        # Removing only the disable directive of a subject also changes that
        # subject, so the line of the method after the change is included as well.
        #
        # @param [String] diff
        # @param [Pathname] path of the new file
        #
        # @return [Set<Range<Numeric>>]
        def self.parse(diff, path)
          hunks    = hunks(diff)
          enabling = hunks.select(&method(:enables_subject?)).to_set { |lines| following_line(lines) }

          hunks
            .to_set { |lines| mk_range(*position(lines)) }
            .merge(method_lines(path, enabling).to_set { |line| line..line })
        end

        # Parse a unified diff into the lines of the new file with changed code
        #
        # Changes to comments and blank lines do not count. A line of code replaced
        # with one of these does, as this removes the code.
        #
        # @param [String] diff
        #
        # @return [Array<Numeric>]
        #   for removed lines, the point halfway between the lines around them
        def self.code_lines(diff)
          hunks(diff).flat_map do |lines|
            range = mk_range(*position(lines))

            if lines.grep(REMOVED_REGEXP).all?(REMOVED_COMMENT_REGEXP)
              added_code(range.begin, lines)
            else
              range.begin.integer? ? range.to_a : range.begin
            end
          end
        end

        def self.added_code(start, lines)
          lines
            .grep(ADDED_REGEXP)
            .each_with_index
            .filter_map { |line, index| start + index unless ADDED_COMMENT_REGEXP.match?(line) }
        end
        private_class_method :added_code

        def self.hunks(diff)
          diff.lines.slice_before(REGEXP).select { |lines| REGEXP.match?(lines.first) }
        end
        private_class_method :hunks

        def self.position(lines)
          REGEXP.match(lines.first).captures.map { |capture| Integer(capture || 1) }
        end
        private_class_method :position

        def self.following_line(lines)
          start, length = position(lines)

          start + [length, 1].max
        end
        private_class_method :following_line

        def self.enables_subject?(lines)
          lines
            .grep(REMOVED_REGEXP)
            .reverse
            .take_while { |line| REMOVED_COMMENT_REGEXP.match?(line) }
            .any?(REMOVED_DISABLE_REGEXP)
        end
        private_class_method :enables_subject?

        def self.method_lines(path, lines)
          return EMPTY_ARRAY if lines.empty?

          ast    = Parser.new.call(path)
          source = path.binread.lines

          lines.flat_map { |line| ast.method_lines(code_line(source, line)) }
        end
        private_class_method :method_lines

        def self.code_line(source, line)
          line + source.drop(line.pred).take_while { |text| COMMENT_REGEXP.match?(text) }.length
        end
        private_class_method :code_line

        def self.mk_range(start, length)
          if length.zero?
            point = start + 0.5
            point..point
          else
            start..(start + length.pred)
          end
        end
        private_class_method :mk_range
      end # Ranges
    end # Diff
  end # Repository
end # Ranges
