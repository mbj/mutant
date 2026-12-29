# frozen_string_literal: true

RSpec.shared_context 'framework integration setup' do
  def system_with_gemfile(*command)
    Kernel.system(
      {
        'CI'             => '1',
        'BUNDLE_GEMFILE' => gemfile,
        'BUNDLE_PATH'    => 'vendor/bundle'
      },
      *command
    )
  end

  around do |example|
    Bundler.with_unbundled_env do
      Dir.chdir(TestApp.root) do
        Kernel.system(
          { 'BUNDLE_PATH' => 'vendor/bundle' },
          'bundle', 'install', '--gemfile', gemfile
        ) || fail('Bundle install failed!')
        example.run
      end
    end
  end

  # The tests take milliseconds, but a slow CI machine can exceed the default timeout of 5 seconds
  let(:effective_base_cmd) do
    command = [*base_cmd, '--mutation-timeout', '60']

    if ENV.key?('MUTANT_JOBS')
      [*command, '--jobs', ENV.fetch('MUTANT_JOBS')]
    else
      command
    end
  end
end

RSpec.shared_examples_for 'framework integration' do
  include_context 'framework integration setup'

  specify 'it allows to kill mutations' do
    expect(
      system_with_gemfile(
        *effective_base_cmd,
        'TestApp::Literal#string'
      )
    ).to be(true)
  end

  specify 'it allows to exclude mutations' do
    expect(
      system_with_gemfile(
        *effective_base_cmd,
        '--ignore-subject',
        'TestApp::Literal#uncovered_string',
        '--',
        'TestApp::Literal#string',
        'TestApp::Literal#uncovered_string'
      )
    ).to be(true)
  end

  specify 'fails to kill mutations when they are not covered' do
    expect(
      system_with_gemfile(
        *effective_base_cmd,
        'TestApp::Literal#uncovered_string'
      )
    ).to be(false)
  end

  specify 'fails when some mutations are not covered' do
    expect(
      system_with_gemfile(
        *effective_base_cmd,
        'TestApp::Literal'
      )
    ).to be(false)
  end
end

RSpec.shared_examples_for 'framework integration with test file arguments' do |directory|
  include_context 'framework integration setup'

  def mutant_run(argument)
    system_with_gemfile(*effective_base_cmd, '--integration-argument', argument, 'TestApp::Literal#string')
  end

  specify 'it loads the test files of a directory' do
    expect(mutant_run(directory)).to be(true)
  end

  specify 'it fails when there are no test files' do
    expect(mutant_run('lib/test_app')).to be(false)
  end
end
