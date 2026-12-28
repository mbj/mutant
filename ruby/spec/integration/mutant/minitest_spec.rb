# frozen_string_literal: true

require './spec/shared/framework_integration_behavior'

RSpec.describe 'minitest integration', mutant: false do
  let(:base_cmd) do
    %w[
      bundle exec mutant run
      --include minitest
      --include lib
      --require test_app
      --integration minitest
      --usage opensource
    ]
  end

  let(:gemfile) { 'minitest/Gemfile' }

  it_behaves_like 'framework integration'
end
