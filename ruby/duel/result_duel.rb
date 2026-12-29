# frozen_string_literal: true

require_relative 'duel_helper'

# The main process records each result, and prints the progress while the
# workers run
duel 'result: record 30 mutations' do
  once do
    subject   = invoice_subject(:line_total)
    mutations = Array.new(30) { |index| line_total_mutation(subject, index) }
    selector  = Mutant::Selector::Expression.new(integration: integration([test(0, 'DuelInvoice')]))
    @env      = env.with(mutations:, selector:, subjects: [subject])

    # The tests kill mutation 1, and the session is only written for alive ones
    @responses = Array.new(30) do |mutation_index|
      result = mutation_index_result(1).with(mutation_index:)
      Mutant::Parallel::Response.new(error: nil, job: 0, log: EMPTY_LOG, result:)
    end
    subject.mutations
  end
  sink = Mutant::Mutation::Runner::Sink.new(env: @env)
  @responses.each { |response| sink.response(response) }
end

# Each progress report adds up all results so far
duel 'report: progress of 200 subjects' do
  once do
    @result = env_result(Array.new(200) { |number| subject_result(number, 20) })
    @format = Mutant::Reporter::CLI.build(StringIO.new).format
    @result.coverage # warms up what the subject results memoize
  end
  payload = @result.with(runtime: 60.0)
  @format.progress(Mutant::Parallel::Status.new(active_jobs: Set.new, done: false, payload:))
end

duel 'report: 20 subjects with alive mutations' do
  once { @result = env_result(Array.new(20) { |number| subject_result(number, 20) }) }
  Mutant::Reporter::CLI.build(StringIO.new).report(@result)
end

duel 'session: dump 100 mutations' do
  once { @result = subject_result(0, 100) }
  Mutant::Result::Subject::CODEC.dump(@result)
end

duel 'session: load 25 mutations' do
  once { @hash = Mutant::Result::Subject::CODEC.dump(subject_result(0, 25)).from_right }
  Mutant::Result::Subject::CODEC.load(@hash)
end
