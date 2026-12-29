# frozen_string_literal: true

require_relative 'duel_helper'

# Mostly waits for the forked process, so only the counts are steady
duel 'isolation: run a mutation in a fork', judge: :counted do
  once { @isolation = Mutant::Isolation::Fork.new(capture_output: true, world: Mutant::WORLD) }
  @isolation.call(nil) { :result }
end

duel_process 'boot: require mutant', code: %(require "mutant")
