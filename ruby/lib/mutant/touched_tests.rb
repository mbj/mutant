# frozen_string_literal: true

module Mutant
  # Tests that changed since a revision
  #
  # A change inside of a test only touches that test. Any other change, such as to
  # its setup or to a helper method, touches the tests of the group around it. A
  # change outside of all groups touches every test of the file.
  class TouchedTests
    include Adamantium, Anima.new(:diffs, :tests, :world)

    LOCATION     = /\A(.+?)(?::(\d+))?(?:\[.*\])?\z/
    IGNORED_LINE = /\A\s*(?:#|\z)/

    private_constant(*constants(false))

    # Touched tests
    #
    # @return [Array<Test>]
    def call = tests.select { |test| positions.fetch(test).any?(&method(:touched?)) }

  private

    # Frameworks do not report a line for tests that a file includes from another
    # one, so these are touched by any change to that file.
    def touched?((path, lines))
      lines.empty? ? changed_lines.key?(path) : touched_lines.fetch(path, EMPTY_ARRAY).intersect?(lines)
    end

    # The lines of each test by file
    def positions = tests.to_h { |test| [test, test_positions(test)] }
    memoize :positions

    def test_positions(test)
      test
        .locations
        .map { |location| LOCATION.match(location).captures }
        .group_by { |path, _line| world.pathname.new(path).expand_path }
        .transform_values { |captures| captures.filter_map { |_path, line| line && Integer(line, 10) } }
    end

    def changed_lines
      positions
        .each_value
        .flat_map(&:keys)
        .uniq
        .to_h { |path| [path, code_lines(path)] }
        .reject { |_path, lines| lines.empty? }
    end
    memoize :changed_lines

    def code_lines(path)
      ranges = diffs.flat_map { |diff| diff.changed_ranges(path).to_a }

      return ranges if ranges.empty?

      source = path.read.lines

      ranges
        .flat_map { |range| range.begin.integer? ? range.to_a : range.begin }
        .reject { |line| line.integer? && IGNORED_LINE.match?(source.fetch(line.pred)) }
    end

    def touched_lines
      changed_lines.to_h do |path, lines|
        test_lines = positions.values.select { |files| files.key?(path) }.flat_map { |files| files.fetch(path) }

        [path, group_lines(path, lines, test_lines)]
      end
    end
    memoize :touched_lines

    # Unless mutant can parse the file, the change touches all of its tests
    def group_lines(path, lines, test_lines)
      Parser.parse(path.read).either(
        ->(_error) { test_lines },
        ->(ast) { lines.flat_map { |line| lines_of_group(ast.enclosing_lines(line), test_lines) } }
      )
    end

    def lines_of_group(groups, test_lines)
      groups.map { |group| test_lines.select(&group.public_method(:cover?)) }.detect(&:any?) || test_lines
    end
  end # TouchedTests
end # Mutant
