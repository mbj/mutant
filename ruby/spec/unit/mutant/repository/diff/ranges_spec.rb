# frozen_string_literal: true

RSpec.describe Mutant::Repository::Diff::Ranges do
  let(:diff) do
    Tempfile.open('old') do |old_file|
      old_file.write(old)
      old_file.flush
      Tempfile.open('new') do |new_file|
        new_file.write(new)
        new_file.flush
        stdout, status = Open3.capture2(
          *%W[
            git
            diff
            --no-index
            --unified=0
            --
            #{old_file.path}
            #{new_file.path}
          ]
        )

        fail unless [0, 256].include?(status.to_i)

        stdout
      end
    end
  end

  describe '.parse' do
    def apply
      described_class.parse(diff)
    end

    context 'on empty diff' do
      let(:old) { '' }
      let(:new) { '' }

      it 'returns empty set' do
        expect(apply).to eql(Set.new)
      end
    end

    context 'on empty old' do
      let(:old) { '' }

      context 'adding a single line' do
        let(:new) do
          <<~'STR'
            a
          STR
        end

        it 'returns expected set' do
          expect(apply).to eql([1..1].to_set)
        end
      end

      context 'adding a multiple lines' do
        let(:old) { '' }

        let(:new) do
          <<~'STR'
            a
            b
          STR
        end

        it 'returns expected set' do
          expect(apply).to eql([1..2].to_set)
        end
      end
    end

    context 'on empty new' do
      let(:new) { '' }

      context 'removing a single line' do
        let(:old) do
          <<~'STR'
            a
          STR
        end

        it 'returns expected set' do
          expect(apply).to eql([0.5..0.5].to_set)
        end
      end

      context 'removing a multiple lines' do
        let(:old) do
          <<~'STR'
            a
            b
          STR
        end

        it 'returns expected set' do
          expect(apply).to eql([0.5..0.5].to_set)
        end
      end
    end

    context 'single line modification' do
      let(:old) do
        <<~'STR'
          a
          b
          c
          a
        STR
      end

      let(:new) do
        <<~'STR'
          a
          b
          b
          a
        STR
      end

      it 'returns expected set' do
        expect(apply).to eql([3..3].to_set)
      end
    end

    context 'nonempty old and new' do
      context 'single line addition' do
        let(:old) do
          <<~'STR'
            a
            b
            a
          STR
        end

        let(:new) do
          <<~'STR'
            a
            b
            b
            a
          STR
        end

        it 'returns expected set' do
          expect(apply).to eql([3..3].to_set)
        end
      end
      context 'multi line modification' do
        let(:old) do
          <<~'STR'
            a
            b
            c
            d
            a
          STR
        end

        let(:new) do
          <<~'STR'
            a
            b
            b
            b
            a
          STR
        end

        it 'returns expected set' do
          expect(apply).to eql([3..4].to_set)
        end
      end

      context 'line removal' do
        let(:old) do
          <<~'STR'
            a
            b
            c
            d
          STR
        end

        let(:new) do
          <<~'STR'
            a
            d
          STR
        end

        it 'returns the point between the lines around it' do
          expect(apply).to eql([1.5..1.5].to_set)
        end
      end

      context 'modification after a line removal' do
        let(:old) do
          <<~'STR'
            a
            b
            c
            d
            e
          STR
        end

        let(:new) do
          <<~'STR'
            a
            d
            f
          STR
        end

        it 'returns line numbers of the new file' do
          expect(apply).to eql([1.5..1.5, 3..3].to_set)
        end
      end

      context 'modification that removes lines' do
        let(:old) do
          <<~'STR'
            a
            b
            c
            d
          STR
        end

        let(:new) do
          <<~'STR'
            a
            e
            d
          STR
        end

        it 'returns line numbers of the new file' do
          expect(apply).to eql([2..2].to_set)
        end
      end
    end
  end

  describe '.code_lines' do
    def apply = described_class.code_lines(diff)

    let(:old) { "a\nb\n# c\n\nd\n" }

    {
      'an unchanged file'                     => ["a\nb\n# c\n\nd\n",                []],
      'added code'                            => ["a\nb\nx\ny\n# c\n\nd\n",          [3, 4]],
      'code added with comments, blank lines' => ["a\nb\n\n  # x\n  y\n# c\n\nd\n", [5]],
      'changed code'                          => ["a\nx\n# c\n\nd\n",                [2]],
      'removed code'                          => ["a\n# c\n\nd\n",                   [1.5]],
      'code replaced with a comment'          => ["a\n# b\n# c\n\nd\n",              [2]],
      'code replaced with a blank line'       => ["a\n\n# c\n\nd\n",                 [2]],
      'code and comments replaced'            => ["a\nx\n  # y\nd\n",                [2, 3]],
      'a changed comment'                     => ["a\nb\n  # é\n\nd\n",              []],
      'a comment replaced with code'          => ["a\nb\nx\n\nd\n", [3]],
      'an interpolation at the line start'    => ["a\n\#{b}\nd\n", [2]],
      'a removed comment and a blank line'    => ["a\nb\nd\n",                       []],
      'several changes'                       => ["x\nb\n# c\n\ny\n",                [1, 5]]
    }.each do |name, (new, expected)|
      context "with #{name}" do
        let(:new) { new }

        it { expect(apply).to eql(expected) }
      end
    end
  end
end
