# frozen_string_literal: true

module Mutant
  module Repository
    class Diff
      module Ranges
        DECIMAL = /(?:0|[1-9]\d*)/
        REGEXP  = /\A@@ -#{DECIMAL}(?:,#{DECIMAL})? \+(#{DECIMAL})(?:,(#{DECIMAL}))? @@/

        REMOVED_REGEXP         = /\A-/
        REMOVED_COMMENT_REGEXP = /\A-\s*#/
        REMOVED_DISABLE_REGEXP = /\A-\s*#(?:.*\s)?mutant:disable\s/

        private_constant(*constants(false))

        # Parse a unified diff into ranges of lines in the new file
        #
        # Git reports removed lines as an empty range after the line before them.
        # These become the point halfway to the next line, which only overlaps
        # line ranges that contain both of these lines.
        #
        # Removing only the disable directive of a subject also changes that
        # subject, so the line after the change is included as well.
        #
        # @param [String]
        #
        # @return [Set<Range<Numeric>>]
        def self.parse(diff)
          diff.lines.slice_before(REGEXP).flat_map(&method(:parse_ranges)).to_set
        end

        def self.parse_ranges(lines)
          match = REGEXP.match(lines.first) or return EMPTY_ARRAY

          start, length = match.captures.map { |capture| Integer(capture || 1) }

          ranges = [mk_range(start, length)]
          ranges << mk_range(start + [length, 1].max, 1) if enables_subject?(lines)
          ranges
        end
        private_class_method :parse_ranges

        def self.enables_subject?(lines)
          lines
            .grep(REMOVED_REGEXP)
            .reverse
            .take_while { |line| REMOVED_COMMENT_REGEXP.match?(line) }
            .any?(REMOVED_DISABLE_REGEXP)
        end
        private_class_method :enables_subject?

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
