<!--
Copyright (C) 2020-2026 Arm Limited or its affiliates and Contributors. All rights reserved.
SPDX-License-Identifier: Apache-2.0
-->
# Contribution Guide

We appreciate contributions to this action. We are committed to fostering a welcoming community; please review the [Code of Conduct](./CODE_OF_CONDUCT.md).

There are several ways to contribute:

- Raise an issue found via [GitHub Issues](https://github.com/ARM-software/update-go-action/issues).
- Open a [pull request](https://github.com/ARM-software/update-go-action/pulls) to provide a fix, add an enhancement, or improve the documentation.


## How to Contribute Documentation or Code

Please keep contributions small and independent. We would much rather have multiple pull requests for each thing done
rather than have them all in the same one. This will help us review, give feedback and merge in the changes. The
normal process to make a change is as follows:

1. Fork the repository.
2. Make your change and add or update tests where appropriate. Please match the existing documentation and coding style.
3. Add a news file describing the changes and add it in the `/changes` directory, see the section [News Files](#news-files) below.
4. Write a [good commit message](http://tbaggery.com/2008/04/19/a-note-about-git-commit-messages.html).
5. Push to your fork.
6. Submit a pull request.

We will review the proposed change as soon as we can and, if needed, give feedback. Please bear in mind that the action
is used across a large number of use cases. This means we may ask for changes not only to ensure
that the proposed change meets our quality criteria, but also to make sure that the change is generally useful and
doesn't impact other use cases or maintainability.

### Local validation

For most functional changes, run the local test harness before opening a pull request:

```bash
bash testing/run_tests_locally.sh
```

The local test harness requires `bash`, `git`, `go`, and `jq`.

### News Files

News files serve a different purpose to commit messages, which are generally written to inform developers of the
project. News files form part of the release notes, so they should be written for users of the action rather than for repository maintainers.

- At least, one news file should be added for each Merge/Pull request to the directory `/changes`.
- The text of the file should be a single line describing the change and/or impact to the user.
- The filename of the news file should take the form `<number>.<extension>`, e.g, `20191231.feature` where:
  - The number is either the issue number or, if no issue exists, the date in the form `YYYYMMDDHHMM`.
  - The extension should indicate the type of change as described in the following table:

| Change Type                                                                                                             | Extension  | Version Impact  |
|-------------------------------------------------------------------------------------------------------------------------|------------|-----------------|
| Backwards compatibility breakages or significant changes denoting a shift direction.                                    | `.major`   | Major increment |
| New features and enhancements (non breaking).                                                                           | `.feature` | Minor increment |
| Bug fixes or corrections (non breaking).                                                                                | `.bugfix`  | Patch increment |
| Documentation impacting the consumer of the package or action.                                                           | `.doc`     | N/A             |
| Deprecation of functionality or interfaces (not actual removal, for this use `.major`).                                 | `.removal` | None            |
| Changes to the repository that do not impact functionality e.g. build scripts change.                                   | `.misc`    | None            |

For this repository, prefer `.feature` or `.bugfix` when a change affects the action's behaviour, inputs, release flow, or user-facing usage. Reserve `.misc` for internal-only repository chores with no action-consumer impact.

You can also use the [continuous delivery tools](https://github.com/ARMmbed/continuous-delivery-scripts) to generate those files.
```bash
  pip install continuous-delivery-scripts
  cd-create-news-file --type <change type> "<message>"
```


## Merging the Pull Request

When merging the pull request we will squash merge the changes, give it a title which provides context to
the changes:

- `<emoji> <Issue-Number> <Change Summary> (#<Pull Request Number>)`

An emoji is used to highlight what has occurred in the change. Commonly used emojis can be seen below, but for a full
list please see [Gitmoji](https://gitmoji.carloscuesta.me/):

Emoji | Topic(s)
------|---------
✨ | New features or enhancements.
🐛 | Bug / defect fixes.
🔒 | Fixing security issues.
⚡️ | Improving performance.
♻️ | Refactoring or addressing technical debt.
💥 | Breaking changes or removing functionality.
❗️ | Notice of deprecation.
📝 | Writing or updating documentation.
👷 | Adding to the CI or build system.
💚️ | Fixing CI or build system issues.
🚀 | Releasing or deploying.

For more on versioning and release behaviour, see the [README](./README.md) and [development guide](./DEVELOPMENT.md).

Thank you
