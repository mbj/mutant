# frozen_string_literal: true

require_relative 'duel_helper'

# Runs once for every mutation. Mutations memoize, so each iteration needs a new one.
{
  'identify' => :identification.to_proc,
  'diff'     => ->(mutation) { mutation.diff.diff },
  'code'     => :monkeypatch.to_proc
}.each do |name, block|
  duel "mutation: #{name}" do |n|
    once do
      @subject  = invoice_subject(:line_total)
      @mutation = line_total_mutation(@subject, 3)
      block.call(@mutation) # warms up what the subject memoizes
    end
    mutations = untimed { Array.new(n) { @mutation.with(subject: @subject) } }
    mutations.each(&block)
  end
end
