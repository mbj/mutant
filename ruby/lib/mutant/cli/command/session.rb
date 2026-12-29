# frozen_string_literal: true

module Mutant
  module CLI
    class Command
      class Session < self
        NAME              = 'session'
        SHORT_DESCRIPTION = 'Session history subcommands'

        RESULTS_DIR = Result::SessionFiles::DIRECTORY

        GZIP_MAGIC = [0x1F, 0x8B].pack('C2')

        private_constant(:GZIP_MAGIC)

      private

        def session_files
          Result::SessionFiles.new(world:).paths
        end

        def load_session_file(path)
          world.parse_json(read_session_file(path))
            .bind(&Result::Session::CODEC.load_transform.public_method(:call))
        end

        def read_session_file(path)
          content = path.binread

          content.start_with?(GZIP_MAGIC) ? Zlib.gunzip(content) : content
        end

        # Shared base for commands that operate on a session
        class SessionCommand < self
          OPTIONS = %i[add_session_id_option].freeze

          UUID_FORMAT = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/

          private_constant(:UUID_FORMAT)

          def display_config
            @display_config || Reporter::CLI::Printer::DisplayConfig::DEFAULT
          end

          def action
            path = resolve_session_path

            return Either::Left.new('No sessions found') unless path
            return Either::Left.new("Session file not found: #{path}") unless path.file?

            load_session_file(path).either(
              lambda { |error|
 Either::Left.new("Failed to load session: #{error}\nRun `mutant session gc` to remove incompatible sessions.")
              },
              method(:run_report)
            )
          end

        private

          def add_session_id_option(parser)
            parser.on('--session-id=ID', 'Session ID to operate on (default: latest)') do |value|
              fail(OptionParser::InvalidArgument, "invalid UUID format: #{value}") unless UUID_FORMAT.match?(value)

              @session_id = value
            end
          end

          def add_verbose_option(parser)
            parser.separator("\nDisplay Options:\n\n")
            parser.on('--verbose', 'Show verbose output') do
              @display_config = Reporter::CLI::Printer::DisplayConfig::VERBOSE
            end
          end

          def resolve_session_path
            if @session_id
              compressed = world.pathname.new("#{RESULTS_DIR}/#{@session_id}.json.gz")

              compressed.file? ? compressed : world.pathname.new("#{RESULTS_DIR}/#{@session_id}.json")
            else
              session_files.last
            end
          end

          def run_report(session)
            print("Session:  #{session.session_id}")

            print_report(session)
          end

          abstract_method :print_report
        end # SessionCommand

        class List < self
          NAME              = 'list'
          SHORT_DESCRIPTION = 'List past mutation testing sessions'
          SUBCOMMANDS       = [].freeze

          HEADER_FORMAT    = '%-6s  %-10s  %-8s  %-10s  %-10s  %-36s  %s'
          ROW_FORMAT       = '%-6s  %-10s  %-8s  %-10s  %-10s  %-36s  %s'
          INCOMPATIBLE = '--------------- [incompatible] ---------------'

          def action
            print_header
            session_files.reverse_each(&method(:print_session))

            Either::Right.new(nil)
          end

        private

          def print_header
            print(HEADER_FORMAT % ['ALIVE', 'MUTATIONS', 'SUBJECTS', 'RUNTIME', 'KILLTIME', 'SESSION ID', 'TIMESTAMP'])
          end

          def print_session(path)
            load_session_file(path).either(
              ->(_error) { print(colorize_unsupported(path)) },
              method(:print_session_row)
            )
          end

          def print_session_row(session)
            subjects = session.subject_results

            print(ROW_FORMAT % [
              subjects.sum(&:amount_mutations_alive),
              subjects.sum(&:amount_mutations),
              subjects.length,
              format_time(session.runtime),
              format_time(session.killtime),
              session.session_id,
              session.timestamp.strftime('%Y-%m-%d %H:%M:%S')
            ])
          end

          def format_time(seconds)
            '%.2fs' % seconds
          end

          def colorize_unsupported(path)
            session_id = path.basename.to_s.delete_suffix('.gz').delete_suffix('.json')

            Unparser::Color::RED.format(INCOMPATIBLE.ljust(54)) + session_id
          end
        end # List

        class Show < SessionCommand
          include Mutant::Reporter::CLI::Printer::AliveResults

          NAME              = 'show'
          SHORT_DESCRIPTION = 'Show results of a past session'
          SUBCOMMANDS       = [].freeze
          OPTIONS           = (superclass::OPTIONS + %i[add_verbose_option]).freeze

        private

          def print_report(session)
            covered, failed = session.subject_results.reject(&:success?).partition(&:unexpectedly_covered?)

            print("Time:     #{session.timestamp.strftime('%Y-%m-%d %H:%M:%S')}")
            print("Version:  #{session.mutant_version}")
            print("Ruby:     #{session.ruby_version}")
            print_amounts(session.subject_results)
            print_alive_results(failed)
            print_covered_subjects(covered)

            Either::Right.new(nil)
          end

          def print_amounts(subject_results)
            print("Subjects: #{subject_results.length}")
            print("Alive:    #{subject_results.sum(&:amount_mutations_alive)}")
            print("Pending:  #{subject_results.sum(&:amount_mutations_pending)}")
          end

          def print_covered_subjects(subject_results)
            return if subject_results.empty?

            print(COVERED_EXPLANATION)
            subject_results.each { |subject_result| print(subject_result.identification) }
          end
        end # Show

        class Subject < SessionCommand
          include Mutant::Reporter::CLI::Printer::AliveResults

          NAME              = 'subject'
          SHORT_DESCRIPTION = 'List subjects or show alive mutations for a specific subject'
          SUBCOMMANDS       = [].freeze
          OPTIONS           = (superclass::OPTIONS + %i[add_verbose_option]).freeze

          HEADER_FORMAT = '%-6s  %-7s  %-6s  %s'
          ROW_FORMAT    = '%-6s  %-7s  %-6s  %s'

          def parse_remaining_arguments(arguments)
            case arguments.length
            when 0 then Either::Right.new(self)
            when 1
              @expression = Mutant::Util.one(arguments)
              Either::Right.new(self)
            else
              Either::Left.new('Expected zero or one subject expression argument')
            end
          end

        private

          def print_report(session)
            if @expression
              print_subject_detail(session)
            else
              print_subject_list(session)
            end
          end

          def print_subject_list(session)
            print(HEADER_FORMAT % %w[ALIVE PENDING TOTAL SUBJECT])

            session.subject_results
              .sort_by { |subject_result| -subject_result.amount_mutations_alive }
              .each(&method(:print_subject_row))

            Either::Right.new(nil)
          end

          def print_subject_row(subject_result)
            print(ROW_FORMAT % [
              subject_result.amount_mutations_alive,
              subject_result.amount_mutations_pending,
              subject_result.amount_mutations,
              subject_result.expression_syntax
            ])
          end

          def print_subject_detail(session)
            subject_result = session.subject_results.detect do |subject_result|
              subject_result.expression_syntax.eql?(@expression)
            end

            return Either::Left.new("Subject not found: #{@expression}") unless subject_result

            print_alive_results([subject_result])

            Either::Right.new(nil)
          end
        end # Subject

        class GC < self
          NAME              = 'gc'
          SHORT_DESCRIPTION = 'Remove incompatible and old session results'
          SUBCOMMANDS       = [].freeze
          OPTIONS           = %i[add_gc_options].freeze

          DEFAULT_KEEP = Result::SessionFiles::KEEP

          def initialize(*)
            super
            @keep = DEFAULT_KEEP
          end

          def action
            incompatible, compatible = partition_sessions

            incompatible.each(&:delete)

            excess = compatible.length > @keep ? compatible.first(compatible.length - @keep) : []
            excess.each(&:delete)

            print("Removed #{incompatible.length + excess.length} session(s)")

            Either::Right.new(nil)
          end

        private

          def add_gc_options(parser)
            parser.on('--keep=N', Integer, "Keep N most recent sessions (default: #{DEFAULT_KEEP})") do |value|
              @keep = value
            end
          end

          def partition_sessions
            incompatible = []
            compatible   = []

            session_files.each do |path|
              load_session_file(path).either(
                ->(_error) { incompatible << path },
                ->(_session) { compatible << path }
              )
            end

            [incompatible, compatible]
          end

        end # GC

        SUBCOMMANDS = [List, Show, Subject, GC].freeze
      end # Session
    end # Command
  end # CLI
end # Mutant
