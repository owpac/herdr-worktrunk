# Changelog

The changes of each release of herdr-worktrunk. The workflow release-pr writes this file.

## [v2026.12.2](https://github.com/owpac/herdr-worktrunk/releases/tag/2026.12.2)

### Build and CI

- **deps:** bump the actions group across 2 directories with 1 update ([#47](https://github.com/owpac/herdr-worktrunk/pull/47))
- **deps:** bump the owpac group across 1 directory with 3 updates ([#46](https://github.com/owpac/herdr-worktrunk/pull/46))
- **release:** push the release tag with the token of the GitHub App ([#49](https://github.com/owpac/herdr-worktrunk/pull/49))

## [v2026.12.1](https://github.com/owpac/herdr-worktrunk/releases/tag/2026.12.1)

### Build and CI

- release with the workflows of owpac/actions, and Dependabot each week ([#44](https://github.com/owpac/herdr-worktrunk/pull/44))

## [v2026.11.36](https://github.com/owpac/herdr-worktrunk/releases/tag/2026.11.36)

### Bug fixes

- the observer runs the binary of a new version at once after an install ([#40](https://github.com/owpac/herdr-worktrunk/pull/40))
- the observer follows the active version that herdr gives, in place of a hand-over at the build ([#42](https://github.com/owpac/herdr-worktrunk/pull/42))

## [v2026.11.35](https://github.com/owpac/herdr-worktrunk/releases/tag/2026.11.35)

### Bug fixes

- install.sh downloads the release binary when the checkout is the commit of the tag ([#38](https://github.com/owpac/herdr-worktrunk/pull/38))

## [v2026.11.34](https://github.com/owpac/herdr-worktrunk/releases/tag/2026.11.34)

### Features

- the popups take the colors of the herdr theme ([#36](https://github.com/owpac/herdr-worktrunk/pull/36))

## [v2026.11.33](https://github.com/owpac/herdr-worktrunk/releases/tag/2026.11.33)

### Features

- the command remove --path removes a worktree for another plugin ([#34](https://github.com/owpac/herdr-worktrunk/pull/34))

### Bug fixes

- the observer keeps the workspace of a worktree when the agent leaves it ([#35](https://github.com/owpac/herdr-worktrunk/pull/35))

### Documentation

- remove the origin of the build and release method ([#32](https://github.com/owpac/herdr-worktrunk/pull/32))

## [v2026.11.32](https://github.com/owpac/herdr-worktrunk/releases/tag/2026.11.32)

### Features

- manage the worktrees with wt, and keep 1 worktree = 1 workspace
- show a small message box when a popup cannot work
- replace the wt picker with a fzf picker
- ask with a Cancel and an action button
- remove with ⌫ in the picker, and add the preview tabs
- ask in a small popup with Cancel and a red Delete button
- remove the worktrees of merged pull requests in the observer ([#5](https://github.com/owpac/herdr-worktrunk/pull/5))
- remove the worktrees of finished PRs, and clean the old worktrees ([#7](https://github.com/owpac/herdr-worktrunk/pull/7))
- the popups picker and cleaner follow the design of herdr-bar ([#8](https://github.com/owpac/herdr-worktrunk/pull/8))
- the cleaner lists all the worktrees and checks them in the background ([#9](https://github.com/owpac/herdr-worktrunk/pull/9))
- the cleaner proves the leftovers with layers, on any forge ([#10](https://github.com/owpac/herdr-worktrunk/pull/10))
- a GitLab backend for the pull requests, with glab ([#14](https://github.com/owpac/herdr-worktrunk/pull/14))
- a Gitea and Forgejo backend for the pull requests, with tea ([#15](https://github.com/owpac/herdr-worktrunk/pull/15))
- an Azure DevOps backend for the pull requests, with az ([#16](https://github.com/owpac/herdr-worktrunk/pull/16))
- the observer removes the merged worktrees, with the rule of the cleaner ([#22](https://github.com/owpac/herdr-worktrunk/pull/22))
- the observer tells the user what it does, and a forge error stops one branch only ([#23](https://github.com/owpac/herdr-worktrunk/pull/23))
- the group Waiting shows the idle forks without a proof of the end ([#24](https://github.com/owpac/herdr-worktrunk/pull/24))
- a notification names the worktrees to clean, in place of the daily popup ([#27](https://github.com/owpac/herdr-worktrunk/pull/27))
- the cleaner deletes a worktree with an agent, and the action restore brings a removed worktree back ([#28](https://github.com/owpac/herdr-worktrunk/pull/28))

### Bug fixes

- come back to the main checkout after a deletion, without delay
- run the binary of the last observe command in the observer ([#6](https://github.com/owpac/herdr-worktrunk/pull/6))
- ctrl-a deletes only the visible leftovers, and its popups fit ([#21](https://github.com/owpac/herdr-worktrunk/pull/21))

### Refactoring

- rename the plugin id trunk to herdr-worktrunk
- start the popups without sh
- clearer names and texts for the facts and the verdicts ([#17](https://github.com/owpac/herdr-worktrunk/pull/17))
- one place for each rule of the backends and the cleaner ([#18](https://github.com/owpac/herdr-worktrunk/pull/18))
- types for the forge in place of texts ([#19](https://github.com/owpac/herdr-worktrunk/pull/19))
- one state file for delete all, and tests of the Gitea backend ([#20](https://github.com/owpac/herdr-worktrunk/pull/20))

### Documentation

- explain the features with diagrams and images ([#11](https://github.com/owpac/herdr-worktrunk/pull/11))
- worktrees that live and die with the work ([#12](https://github.com/owpac/herdr-worktrunk/pull/12))
- the action clean lists all the worktrees, and the limits of the observer ([#25](https://github.com/owpac/herdr-worktrunk/pull/25))
- the config of the plugin has no agent_mode ([#26](https://github.com/owpac/herdr-worktrunk/pull/26))
- the README gives the rules to copy into the instructions of the agents ([#29](https://github.com/owpac/herdr-worktrunk/pull/29))

### Build and CI

- install the tools with mise, and check the shell scripts
- update the actions and the crates with Dependabot
- **deps:** bump actions/download-artifact
- check docs/make-images with ShellCheck ([#13](https://github.com/owpac/herdr-worktrunk/pull/13))
- a release pull request writes the version and the changelog, like mise ([#30](https://github.com/owpac/herdr-worktrunk/pull/30))

### Other

- list the local files to copy to a new worktree ([#4](https://github.com/owpac/herdr-worktrunk/pull/4))
