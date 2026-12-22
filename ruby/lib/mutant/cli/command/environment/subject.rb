# frozen_string_literal: true

module Mutant
  module CLI
    class Command
      class Environment
        class Subject < self
          NAME              = 'subject'
          SHORT_DESCRIPTION = 'Subject subcommands'

          class List < self
            NAME              = 'list'
            SHORT_DESCRIPTION = 'List subjects'
            SUBCOMMANDS       = EMPTY_ARRAY
            OPTIONS           = (superclass::OPTIONS + %i[add_list_options]).freeze
            FORMAT_TEXT       = 'text'
            FORMAT_JSON       = 'json'
            FORMATS           = [FORMAT_TEXT, FORMAT_JSON].freeze

          private

            def action
              bootstrap.fmap(&method(:list_subjects))
            end

            def add_list_options(parser)
              parser.separator('List:')

              parser.on('--format FORMAT', FORMATS, 'Output format: text|json') do |format|
                @format = format
              end
            end

            # Counts exclude the neutral mutation, which every subject has once
            def list_subjects(env)
              counts = env.subjects.map { |subject| subject.mutations.length - 1 }

              if @format.eql?(FORMAT_JSON)
                print_json(env, counts)
              else
                print_text(env, counts)
              end
            end

            def print_text(env, counts)
              width = counts.max.to_s.length

              print('Subjects in environment: %d' % env.subjects.length)
              print('Mutations in environment: %d' % counts.sum)
              env.subjects.zip(counts) do |subject, count|
                print("#{count.to_s.rjust(width)} #{subject.expression.syntax}")
              end
            end

            def print_json(env, counts)
              subjects = env.subjects.zip(counts).map do |subject, count|
                { 'expression' => subject.expression.syntax, 'mutations' => count }
              end

              print(world.json.generate('subjects' => subjects, 'total_mutations' => counts.sum))
            end
          end

          SUBCOMMANDS = [List].freeze
        end # Subject
      end # Environment
    end # Command
  end # CLI
end # Mutant
