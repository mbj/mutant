# frozen_string_literal: true

require 'open3'
require './spec/shared/framework_integration_behavior'

RSpec.describe 'tldr integration', mutant: false do
  let(:base_cmd) do
    %w[
      bundle exec mutant run
      --include tldr
      --include lib
      --require test_app
      --integration tldr
      --usage opensource
    ]
  end

  let(:gemfile) { 'tldr/Gemfile' }

  it_behaves_like 'framework integration'

  describe 'a project with the default tldr layout' do
    around do |example|
      Bundler.with_unbundled_env do
        Dir.chdir(Pathname.new(TestApp.root).join('tldr', 'project')) do
          Kernel.system(environment, 'bundle', 'install', '--quiet') || fail('Bundle install failed!')
          example.run
        end
      end
    end

    let(:environment) do
      {
        'BUNDLE_GEMFILE' => Pathname.new(TestApp.root).join('tldr', 'Gemfile').to_s,
        'BUNDLE_PATH'    => Pathname.new(TestApp.root).join('tldr', 'vendor', 'bundle').to_s
      }
    end

    def mutant_run(subject)
      Open3.capture2e(
        environment,
        *%w[bundle exec mutant run --include lib --integration tldr --require project --usage opensource],
        subject
      )
    end

    it 'loads the test helper, and kills mutations that recurse infinitely' do
      output, status = mutant_run('Project::Countdown#steps')

      expect(status.success?).to be(true), output
    end

    it 'fails a test whose code exits' do
      output, status = mutant_run('Project::Exiting#value')

      expect(status.success?).to be(false)
      expect(output).to include('neutral:Project::Exiting#value', 'ExitingTest#test_value', 'SystemExit')
    end

    it 'keeps verbose warnings' do
      output, status = Open3.capture2e(
        environment.merge('RUBYOPT' => '-w'),
        *%w[bundle exec mutant run --include lib --integration tldr --require project --usage opensource],
        *%w[--config warning.yml Project::Redefining#value]
      )

      expect(status.success?).to be(false)
      expect(output).to include('neutral:Project::Redefining#value', 'method redefined')
    end

    it 'reports why a test failed' do
      output, status = mutant_run('Project::Broken#value')

      expect(status.success?).to be(false)
      expect(output).to include('neutral:Project::Broken#value', 'BrokenTest#test_value', 'Expected: 2')
    end
  end
end
