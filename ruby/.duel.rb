# frozen_string_literal: true

# Configuration of Duel, which compares the performance of a pull request with
# main: https://github.com/sferik/duel-ruby/blob/main/docs/configuration.md
Duel.configure do |c|
  c.library = 'mutant'
end
