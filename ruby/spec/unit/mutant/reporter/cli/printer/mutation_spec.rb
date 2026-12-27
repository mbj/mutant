# frozen_string_literal: true

RSpec.describe Mutant::Reporter::CLI::Printer::Mutation do
  setup_shared_context

  let(:reportable) { mutation_a }

  describe '.call' do
    context 'on output without color' do
      it_reports <<~'REPORT'
        @@ -1 +1 @@
        -true
        +false
      REPORT
    end

    context 'on output with color' do
      let(:output) { StringIO.new.tap { |io| allow(io).to receive_messages(tty?: true) } }

      it_reports [
        "@@ -1 +1 @@\n",
        "\e[31m-true\n\e[0m",
        "\e[32m+false\n\e[0m"
      ].join
    end

    context 'on mutation without diff' do
      let(:reportable) do
        Mutant::Mutation::Evil.new(node: s(:nil), source: 'true', subject: subject_a)
      end

      it_reports <<~'REPORT'
        --- Internal failure ---
        BUG: A generated mutation did not result in exactly one diff hunk!
        This is an invariant violation by the mutation generation engine.
        Please report a reproduction to https://github.com/mbj/mutant
        Original unparsed source:
        true
        Original AST:
        s(:true)
        Mutated unparsed source:
        true
        Mutated AST:
        s(:nil)
      REPORT
    end
  end
end
