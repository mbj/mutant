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

class ExitingTest < ProjectTest
  cover 'Project::Exiting*'

  def test_value
    Project::Exiting.new.value
    assert_equal(1, 2)
  end
end

class RedefiningTest < ProjectTest
  cover 'Project::Redefining*'

  def test_value
    assert_equal(1, Project::Redefining.new.value)
  end
end
