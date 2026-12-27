# frozen_string_literal: true

module Mutant
  module Repository
    class Diff
      module Ranges
        DECIMAL = /(?:0|[1-9]\d*)/
        REGEXP  = /\A@@ -#{DECIMAL}(?:,#{DECIMAL})? \+(#{DECIMAL})(?:,(#{DECIMAL}))? @@/

        private_constant(*constants(false))

        # Parse a unified diff into ranges of lines in the new file
        #
        # Git reports removed lines as an empty range after the line before them.
        # These become the point halfway to the next line, which only overlaps
        # line ranges that contain both of these lines.
        #
        # @param [String]
        #
        # @return [Set<Range<Numeric>>]
        def self.parse(diff)
          diff.lines.filter_map(&method(:parse_range)).to_set
        end

        def self.parse_range(line)
          match = REGEXP.match(line) or return

          start, length = match.captures

          mk_range(Integer(start), Integer(length || 1))
        end
        private_class_method :parse_range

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
