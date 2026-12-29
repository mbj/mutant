# frozen_string_literal: true

RSpec.describe Mutant::Repository::Diff do
  subject { described_class.new(world:, to: 'to_rev') }

  let(:kernel)     { class_double(Kernel)        }
  let(:line_range) { 4..5                        }
  let(:path)       { Pathname.new('/foo/bar.rb') }
  let(:pathname)   { class_double(Pathname)      }

  let(:world) do
    instance_double(
      Mutant::World,
      kernel:,
      pathname:
    )
  end

  def mk_command_status_result(stdout)
    right(
      instance_double(
        Mutant::World::CommandStatus,
        stdout:
      )
    )
  end

  let(:raw_expectations) do
    [
      {
        receiver:  world,
        selector:  :capture_command,
        arguments: [%w[git rev-parse --show-toplevel]],
        reaction:  { return: mk_command_status_result("/foo\n") }
      },
      {
        receiver:  world,
        selector:  :capture_command,
        arguments: [%w[git diff-index -z to_rev]],
        reaction:  { return: mk_command_status_result(index_stdout) }
      },
      *file_diff_expectations
    ]
  end

  let(:blob)                   { '0123456789abcdef0123456789abcdef01234567' }
  let(:file_diff_expectations) { [] }

  let(:allowed_paths) do
    %w[/foo bar.rb baz.rb].to_h do |path|
      [path, Pathname.new(path)]
    end
  end

  before do
    allow(pathname).to receive(:new, &allowed_paths.public_method(:fetch))
  end

  describe '#changed_code_lines' do
    def apply
      subject.changed_code_lines(path)
    end

    context 'when the file did not change' do
      let(:index_stdout) { '' }

      it 'returns no lines' do
        verify_events { expect(apply).to eql([]) }
      end
    end

    context 'when the file changed' do
      let(:index_stdout) { ":000000 000000 #{blob} #{blob} M\0bar.rb\0" }

      let(:file_diff_expectations) do
        [
          {
            receiver:  world,
            selector:  :capture_command,
            arguments: [%w[git diff-index --text --unified=0 to_rev -- /foo/bar.rb]],
            reaction:  { return: mk_command_status_result("@@ -1 +1 @@\n-a\n+b\n@@ -5 +5,2 @@\n-# c\n+# d\n+e\n") }
          }
        ]
      end

      it 'returns the lines with changed code' do
        verify_events { expect(apply).to eql([1, 6]) }
      end
    end
  end

  describe '#verify' do
    def apply
      subject.verify
    end

    def mk_command_failure(stderr)
      left(instance_double(Mutant::World::CommandStatus, stderr:))
    end

    context 'when git computes the diff' do
      let(:index_stdout) { '' }

      it 'returns the diff' do
        verify_events { expect(apply).to eql(right(subject)) }
      end
    end

    context 'when executed outside of a git repository' do
      let(:raw_expectations) do
        [
          {
            receiver:  world,
            selector:  :capture_command,
            arguments: [%w[git rev-parse --show-toplevel]],
            reaction:  { return: mk_command_failure("fatal: not a git repository\n") }
          }
        ]
      end

      it 'returns the error reported by git' do
        verify_events do
          expect(apply).to eql(
            left("Failed to find the changes to select subjects by: fatal: not a git repository\n")
          )
        end
      end
    end

    context 'when the revision does not exist' do
      let(:raw_expectations) do
        [
          {
            receiver:  world,
            selector:  :capture_command,
            arguments: [%w[git rev-parse --show-toplevel]],
            reaction:  { return: mk_command_status_result("/foo\n") }
          },
          {
            receiver:  world,
            selector:  :capture_command,
            arguments: [%w[git diff-index -z to_rev]],
            reaction:  { return: mk_command_failure("fatal: ambiguous argument 'to_rev'\n") }
          },
          {
            receiver:  world,
            selector:  :capture_command,
            arguments: [%w[git rev-parse --is-shallow-repository]],
            reaction:  { return: shallow_result }
          }
        ]
      end

      let(:git_error) do
        "Failed to find the changes to select subjects by: fatal: ambiguous argument 'to_rev'\n"
      end

      context 'in a full clone' do
        let(:shallow_result) { mk_command_status_result("false\n") }

        it 'returns the error reported by git' do
          verify_events { expect(apply).to eql(left(git_error)) }
        end
      end

      context 'in a shallow clone' do
        let(:shallow_result) { mk_command_status_result("true\n") }

        it 'returns the error reported by git and explains how to fetch the revision' do
          verify_events do
            expect(apply).to eql(left(<<~MESSAGE))
              #{git_error}
              This repository is a shallow clone, so it may not contain the revision.
              Many CI systems only fetch the latest commit. Configure yours to fetch more, see:
              https://github.com/mbj/mutant/blob/main/docs/incremental.md#continuous-integration
            MESSAGE
          end
        end
      end

      context 'when git cannot tell if the clone is shallow' do
        let(:shallow_result) { mk_command_failure("fatal: other\n") }

        it 'returns the error reported by git' do
          verify_events { expect(apply).to eql(left(git_error)) }
        end
      end
    end
  end

  describe '#touches?' do
    def apply
      subject.touches?(path, line_range)
    end

    context 'when file is not touched in the diff' do
      let(:index_stdout) { '' }

      it 'returns false' do
        verify_events { expect(apply).to be(false) }
      end
    end

    context 'when a diff-index entry is invalid' do
      let(:index_stdout) { 'invalid-line' }

      it 'raises error' do
        expect { verify_events { apply } }
          .to raise_error(
            described_class::Error,
            'Invalid git diff-index entry: invalid-line'
          )
      end
    end

    context 'when file is touched in the diff' do
      let(:new_source)      { "\n\n\ndef b\nend\n" }
      let(:old_source)      { "\n\n\ndef a\nend\n" }
      let(:blob_result)     { mk_command_status_result(old_source.b) }

      let(:index_stdout) do
        ":100644 100644 #{blob} 0000000000000000000000000000000000000000 M\0bar.rb\0" \
          ":000000 000000 0000000000000000000000000000000000000000 0000000000000000000000000000000000000000 M\0baz.rb\0"
      end

      let(:file_diff_expectations) do
        [
          {
            receiver:  world,
            selector:  :capture_command,
            arguments: [%W[git cat-file blob #{blob}]],
            reaction:  { return: blob_result }
          },
          *unified_diff_expectations
        ]
      end

      let(:unified_diff_expectations) { [] }

      before do
        root = allowed_paths.fetch('/foo')

        allow(path).to receive_messages(read: new_source)
        allow(root).to receive(:join).and_call_original
        allow(root).to receive(:join).with(allowed_paths.fetch('bar.rb').to_s).and_return(path)
      end

      it 'returns true when the method changed' do
        verify_events { expect(apply).to be(true) }
      end

      context 'and the code of the method is the same' do
        let(:old_source) { "\n\ndef b()\n # é\n 'é'\nend\n" }
        let(:new_source) { "\n\n\ndef b\n 'é'\nend\n"       }

        it 'returns false' do
          verify_events { expect(apply).to be(false) }
        end

        it 'parses the output of git as UTF-8' do
          allow(Mutant::Parser).to receive(:parse).and_call_original

          verify_events { apply }

          expect(Mutant::Parser).to have_received(:parse).with(old_source)
        end
      end

      shared_examples 'the changed lines' do
        let(:unified_diff_expectations) do
          [
            {
              receiver:  world,
              selector:  :capture_command,
              arguments: [%w[git diff-index --text --unified=0 to_rev -- /foo/bar.rb]],
              reaction:  { return: mk_command_status_result(diff_stdout) }
            }
          ]
        end

        {
          "@@ -4 +4 @@ header\n-a\n+b\n@@ -8 +8 @@ header\n-a\n+b\n" => true,
          "@@ -5 +4,0 @@ header\n-a\n"                               => true,
          "@@ -4 +3,0 @@ header\n-a\n"                               => false,
          "@@ -6 +5,0 @@ header\n-a\n"                               => false,
          "@@ -3 +3 @@ header\n-a\n+b\n"                             => false
        }.each do |hunks, expected|
          context "with the hunks #{hunks.inspect}" do
            let(:diff_stdout) { "--- bar.rb\n+++ bar.rb\n#{hunks}" }

            it "returns #{expected}" do
              verify_events { expect(apply).to be(expected) }
            end
          end
        end
      end

      context 'and the old source does not parse' do
        let(:old_source) { 'def b' }

        include_examples 'the changed lines'
      end

      context 'and git does not know the old source' do
        let(:blob_result) { left(instance_double(Mutant::World::CommandStatus)) }

        include_examples 'the changed lines'
      end
    end
  end

  describe 'in a repository' do
    around do |example|
      Dir.mktmpdir do |directory|
        @root = Pathname.new(directory).realpath
        Dir.chdir(@root) { example.run }
      end
    end

    def git(*arguments)
      identity = %w[-c user.name=mutant -c user.email=mutant@example.com]

      Kernel.system('git', *identity, *arguments, exception: true)
    end

    def commit(name, source)
      File.write(name, source)
      git('init', '--quiet')
      git('add', '.')
      git('commit', '--quiet', '--message', 'test')
    end

    let(:diff) { described_class.new(to: 'HEAD', world: Mutant::WORLD) }

    ['é.rb', "a\tb.rb", 'a"b.rb', 'a b.rb'].each do |name|
      it "finds changes to #{name.inspect}" do
        commit(name, "def a = 1\n")
        File.write(name, "def a = 2\n")

        expect(diff.touches?(@root.join(name), 1..1)).to be(true)
        expect(diff.touches_path?(@root.join(name))).to be(true)
      end
    end

    it 'finds changes below a directory with decomposed characters' do
      directory = @root.join("u\u0308").tap(&:mkdir)

      Dir.chdir(directory) do
        commit('a.rb', "def a = 1\n")
        File.write('a.rb', "def a = 2\n")

        expect(diff.touches_path?(@root.join("\u00FC/a.rb"))).to be(true)
      end
    end

    it 'finds changes to files loaded through a symbolic link' do
      @root.join('real').mkdir
      @root.join('link').make_symlink('real')
      commit('real/a.rb', "def a = 1\n")
      File.write('real/a.rb', "def a = 2\n")

      expect(diff.touches?(@root.join('link/a.rb'), 1..1)).to be(true)
    end

    it 'finds no changes to an unchanged file' do
      commit('a.rb', "def a = 1\n")

      expect(diff.touches?(@root.join('a.rb'), 1..1)).to be(false)
    end

    it 'finds changes to a symbolic link' do
      File.write('b.rb', "def a = 1\n")
      File.write('c.rb', "def a = 1\n")
      File.symlink('b.rb', 'a.rb')
      commit('d.rb', '')
      File.delete('a.rb')
      File.symlink('c.rb', 'a.rb')

      expect(diff.touches_path?(@root.join('a.rb'))).to be(true)
    end

    it 'finds changed lines of files that git takes for binary' do
      File.write('.gitattributes', "*.rb -diff\n")
      commit('a.rb', "a\nb\n")
      File.write('a.rb', "a\nc\n")

      expect(diff.changed_code_lines(@root.join('a.rb'))).to eql([2])
    end

    {
      'the removed last line of an endless method'     => [
        "def a = b\n  .c\n  .d\n", "def a = b\n  .c\n", 1..2, true
      ],
      'the body of a heredoc in an endless method'     => [
        "def a = b(<<~X)\n  c\nX\n", "def a = b(<<~X)\n  d\nX\n", 1..1, true
      ],
      'the last line of a method'                      => [
        "def a\n  b end\n", "def a\n  c end\n", 1..2, true
      ],
      'a line removed after an endless method'         => [
        "def a = b\n\ndef c = d\n", "def a = b\ndef c = d\n", 1..1, false
      ],
      'the endless method after one'                   => [
        "def a = b\ndef c = d\n", "def a = b\ndef c = e\n", 1..1, false
      ],
      'a signed method that lost its directive'        => [
        "# mutant:disable\nsig { void }\ndef a = 1\n", "sig { foo }\ndef a = 1\n", 2..2, true
      ],
      'a method that lost its directive and signature' => [
        "# mutant:disable\nsig { void }\ndef a = 1\n", "def a = 1\n", 1..1, true
      ],
      'a method that lost its directive in a macro'    => [
        "# mutant:disable\nfoo(\n  def a = 1\n)\n", "bar(\n  def a = 1\n)\n", 2..2, true
      ],
      'a method that lost its directive to other code' => [
        "# mutant:disable\ndef a = 1\n", "# mutant:disable\nfoo\ndef a = 1\n", 3..3, true
      ],
      'a method that lost a block comment'             => [
        "=begin\nmutant:disable\n=end\ndef a = 1\n", "def a = 1\n", 1..1, true
      ],
      'a method that gained a directive'               => [
        "a\ndef a = 1\n", "a\n# mutant:disable\ndef a = 1\n", 3..3, true
      ]
    }.each do |name, (old, new, lines, expected)|
      it "returns #{expected} for #{name}" do
        commit('a.rb', old)
        File.write('a.rb', new)

        expect(diff.touches?(@root.join('a.rb'), lines)).to be(expected)
      end
    end
  end

  describe '#touches_path?' do
    def apply
      subject.touches_path?(path)
    end

    context 'when file is not touched in the diff' do
      let(:index_stdout) { '' }

      it 'returns false' do
        verify_events { expect(apply).to be(false) }
      end
    end

    context 'when file is touched in the diff' do
      let(:index_stdout) do
        ":000000 000000 0000000000000000000000000000000000000000 0000000000000000000000000000000000000000 M\0bar.rb\0" \
          ":000000 000000 0000000000000000000000000000000000000000 0000000000000000000000000000000000000000 M\0baz.rb\0"
      end

      it 'returns true' do
        verify_events { expect(apply).to be(true) }
      end
    end

    context 'when the name of the file is not valid UTF-8' do
      let(:index_stdout) { ":000000 000000 #{blob} #{blob} M\0\xA4\xA2.rb\0".b }

      it 'finds that file, and no other one' do
        verify_events do
          expect(subject.touches_path?(Pathname.new("/foo/\xA4\xA2.rb"))).to be(true)
          expect(subject.touches_path?(Pathname.new("/foo/\xA4\xA4.rb"))).to be(false)
        end
      end
    end
  end
end
