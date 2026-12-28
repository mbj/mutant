class CountdownTest < ProjectTest
  cover 'Project::Countdown*'

  def test_steps
    assert_equal([3, 2, 1], Project::Countdown.new.steps(3))
    assert_equal([], Project::Countdown.new.steps(0))
  end
end

class BrokenTest < ProjectTest
  cover 'Project::Broken*'

  def test_value
    assert_equal(2, Project::Broken.new.value)
  end
end
