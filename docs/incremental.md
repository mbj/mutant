# Incremental mutation testing

Incremental mutation testing allows you to significantly speed up mutation
analysis, via skipping over subjects that are not changed.

This is an explicit trade off, often worth the downsides.

## Motivation

Despite all efforts in setting up a project for maximum mutation testing
efficiency, running a full pass over all available subjects is not always
desired. On building your branches on CI, and during local commit stage, its
instead more efficient to scope the Mutant run to everything that was
touched in the current branch / commit. The working set of subjects.

For not having to manually keep track of the working set, the `--since` option
allows you to specify a git reference point. Mutant will automatically subset all
available subjects to the ones that where touched since the reference point.

## Usage

Use the `--since git-reference` flag to enable automatic filtering of the
matched subjects to the ones whose code changed since the reference point.

Internally mutant uses `git diff-index git-reference`, which compares your working
tree with the reference point. A subject is selected by this mechanism when git
reports a hunk that overlaps with the current subjects line range. Uncommitted
changes to tracked files count as well, but files you did not `git add` yet do not.

Mutant then compares the code of these subjects with the code at the reference
point, and leaves out the ones that are the same. So a subject is not selected
when you only:

* change its formatting, or the comments in it
* move it to another place in the same class and file

Removing a [`mutant:disable`](/docs/configuration.md#processing-comments) comment
is a change. So is a change to a macro on the same line, such as
`private def foo`. When mutant can not read or parse the old file, for example
because you renamed it, it selects every subject with a changed line.

Mutant also selects the subjects of tests that changed. A change inside of a test
affects that test. A change to its setup, such as a `let` or a helper method, affects
all tests of the group around it. The subjects of a test are the ones it names, by the
[expression](/docs/test-selection.md#expression) selection, even if you select tests by
their recorded coverage. Changes to blank lines and comments do not count.

Mutant only knows the tests that exist now. When you remove all tests of a subject, it
does not select that subject, so run mutant for it without `--since`. It also does not
follow test setup that comes from elsewhere, such as an RSpec `shared_context`, a base
class or a helper module.

## Example

On a branch, executing:

```
mutant run --since main 'ProjectNamespace*'
```

Will run mutation testing against all subjects whose code or tests changed
since the `main` branch. Assuming your project has 100 subjects, and you
touched 2 of them in your branch: Mutant will only select these 2 subjects for
mutation testing.

## Recommended use

Use incremental for any project where a full pass does not fit within acceptable
round trip times for the human mind.

A small 200 loc gem, should probably never use it. Typically its the local per
developer environment that should use incremental first. On CI its recommended
to stay with the full pass as long as possible and switch to incremental mode
when the CI cycle time gets too annoying.

In addition, once using incremental its recommended to run a full pass as a
nightly job.

Incremental is also a good mode to retrofit mutation testing into a legacy
project.

## Choosing a reference point

Mutant accepts any revision that `git diff-index` does. Good reference points are:

* `HEAD~1`, the previous commit.
* `main`, the integration branch, as long as your branch is up to date with it.
* The commit where your branch forked off, if `main` has moved on since then:

  ```sh
  mutant run --since "$(git merge-base main HEAD)" 'ProjectNamespace*'
  ```

Mutant compares with the latest commit of the branch you name. When `main` has
commits that your branch does not, it also selects the subjects those commits
changed, even though you did not touch them. The merge base avoids that.

You can pass `--since` more than once, to select the subjects that changed since any
of the reference points. This is useful for a merge commit, where each parent only
shows the changes of the other side:

```sh
mutant run --since HEAD^1 --since HEAD^2 'ProjectNamespace*'
```

Ranges such as `main..HEAD` or `main...HEAD` do not work, as mutant needs a single
revision.

## Continuous integration

Many CI systems only fetch the latest commit by default, which is known as a
shallow clone. It contains neither `HEAD~1` nor `main`, so mutant fails with:

```
Failed to find the changes to select subjects by: fatal: ambiguous argument 'HEAD~1': unknown revision or path not in the working tree.
```

Configure your CI to fetch the history up to your reference point. On GitHub
Actions, `actions/checkout` fetches one commit unless you set `fetch-depth`. In a
workflow for pull requests, it checks out a merge of the pull request into its base
branch, so `HEAD~1` is the base branch and two commits are enough:

```yaml
on: pull_request

jobs:
  mutant:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 2
      - uses: ruby/setup-ruby@v1
        with:
          bundler-cache: true
      - run: bundle exec mutant run --since HEAD~1
```

To use a branch or a merge base as the reference point, set `fetch-depth: 0`, which
fetches the whole history. CI usually has no local `main` branch, so name the remote
one, as in `--since origin/main`.

## Limitations

Mutant only triggers incremental subject selection for *direct* code changes.
It'll currently not select subjects that were indirectly changed.

Counter examples:

* A change to a constant that results in a behavior change of a subject will
  not trigger that subject to be selected.
* A change to a subject A that causes another subject B to change in behavior,
  will not select subject B.
* Moving a subject below a `private` on a line of its own changes its visibility,
  but not its code, so it will not be selected.

These limitations may be removed in future versions of mutant, work on more
fine grained tracing is underway.
