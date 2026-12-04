# herdr-worktrunk

**Worktrees that live and die with the work.**

Each task gets a git worktree (made by [worktrunk](https://worktrunk.dev)) and its own [herdr](https://herdr.dev) workspace. The agent follows its worktree. When the pull request ends, the plugin removes the worktree and closes its workspace. The cleaner finds the other leftovers, with a proof for each one.

![The popup cleaner: the checks run, then the leftovers go to the group To delete](docs/cleaner.gif)

## Features

- **[Picker](#the-picker)**: open, create or delete a worktree from one popup.
- **[Cleaner](#the-cleaner)**: see all the worktrees, and delete the leftovers. Each leftover has a proof: a finished pull request, a merge into the default branch, or a long time without activity.
- **[Observer](#the-observer)**: the pane of an agent follows its worktree, the workspace of a removed worktree closes, and the worktrees of the finished pull requests go away.
- **[Remove and merge](#actions)**: `wt remove` and `wt merge` for the worktree of the focused workspace, after a question.
- **[Restore](#restore-a-worktree)**: bring back a worktree that the plugin removed, with its tabs, its splits and its agents.

worktrunk creates and removes each worktree, so its hooks run (`pre-start`, `post-start`, `pre-remove`...), and each worktree has the path of `wt`. The plugin replaces the worktree keys of herdr, which use git and `~/.herdr/worktrees`.

```mermaid
flowchart LR
    create["Picker or agent<br/>wt switch --create"] --> worktree["Worktree<br/>+ herdr workspace"]
    worktree --> work["Commits"]
    work --> pr["Pull request"]
    pr -->|merged or closed| observer["Observer<br/>removes the worktree"]
    work -->|merged, or no activity| cleaner["Cleaner<br/>group To delete"]
    cleaner -->|Enter or ctrl-a| remove["wt remove"]
```

## The picker

![The worktree picker](docs/picker.png)

`prefix+shift+g` opens the worktrees and the branches of `wt list` in fzf. Type to filter.

| Key | Result |
|-----|--------|
| `Enter` | Opens the worktree, or the worktree of the branch (wt creates it). A new name gives the first row `+ <name>`: `Enter` creates this worktree. |
| `⌫` | With an empty filter: asks to delete the worktree, then the picker comes back. With text in the filter: erases a character. |
| `Tab`, `shift-Tab` | Change the tab of the preview: `diff` (since the default branch), `log`, `changes` (not committed). |
| `shift-↑`, `shift-↓` | Scroll the preview. |
| `Esc` | Cancels. |

Each row gives the state (`✓` no change, `●` changes, `○` a branch without worktree), the branch and its last commit, then the folder, the lines and the commits since the default branch, the marker of wt and the age. If a row is too long, the folder goes away first.

The worktrunk picker (`wt switch`) has fixed keys (`alt-c`, `alt-x`), and a terminal program never sees `cmd`. Thus the plugin uses fzf, with keys that need no `alt` or `cmd`.

## The cleaner

![The tab checks of the cleaner](docs/cleaner-checks.png)

`prefix+shift+c` lists **all the linked worktrees of the repositories of the herdr workspaces**, at once. Threads check each worktree in the background: its row shows a spinner until the check ends. The leftovers go to the group **To delete** at the top. Then the group **Waiting** shows the worktrees where an idle agent waits without a proof of the end, for example a fork that never opened a pull request: resume the agent in its workspace, or close it. The other worktrees stay in one group for each project, with the reason that keeps them.

| Key | Result |
|-----|--------|
| `↑` `↓` | Move to the next worktree, over the titles of the groups. |
| `Enter` | Asks to delete the worktree. The question gives its reason, for example an open pull request. If an agent is in the worktree, the question tells it, and the deletion closes the agent first. |
| `ctrl-a` | Asks to delete the worktrees of the group To delete that the filter shows. A worktree of another group never goes. |
| `Tab`, `shift-Tab` | Change the tab of the preview: `diff`, `log`, `changes`, and `checks`: the verdict and the result of each layer. |
| `Esc` | Quits. |

A deletion runs `wt remove`: wt keeps a branch that is not merged, and refuses changes that are not committed.

### The layers of proof

The cleaner checks each worktree layer by layer, from the cheapest to the most specific. The tab `checks` shows each layer with its source.

| Layer | Source | Fact |
|-------|--------|------|
| Agent | herdr | An agent is in the worktree: busy, or idle (`idle` or `done`). |
| Changes | `git status` | Changes that are not committed. |
| Merged | `wt list` | The content of the branch is in the default branch: merge, rebase or squash merge. Any forge. |
| Push | git | A branch that was never pushed has no pull request. A deleted remote branch is a hint only. |
| Pull requests | the forge | Open, merged or closed, and the proof that a finished pull request contains the last commit. |
| Activity | git | The days since the last commit, checkout or reset. A `git status` does not count. |

The verdict follows this order:

```mermaid
flowchart TD
    start([Worktree]) --> busy{"Busy agent<br/>or changes?"}
    busy -->|yes| kept1[Kept]
    busy -->|no| open{"Open<br/>pull request?"}
    open -->|yes| kept2[Kept]
    open -->|no| finished{"Finished pull request<br/>with the last commit?"}
    finished -->|yes| delete1[To delete]
    finished -->|no| merged{"Branch merged?"}
    merged -->|yes| own{"Own commits?"}
    own -->|yes| delete2[To delete]
    own -->|no| unused{"1 day without activity,<br/>and no agent?"}
    unused -->|yes| delete2
    unused -->|no| kept6["Kept: new or unused"]
    merged -->|no| nopr{"No pull request,<br/>or never pushed?"}
    nopr -->|no| kept3["Kept: no proof"]
    nopr -->|yes| old{"stale_days days<br/>without activity?"}
    old -->|yes| idle{"Idle agent?"}
    idle -->|no| delete3[To delete]
    idle -->|yes| kept5["Kept: idle agent"]
    old -->|no| kept4["Kept: recent"]
```

A new worktree has the commit of the default branch, so it is "merged" at once. The reflog of the branch tells if it has its own commits: a commit, a cherry-pick or a revert on the branch, after its last reset, pull or merge. A merged branch with its own commits is finished. Without its own commit, a merged worktree goes only without agent, after 1 day without activity, as with `wt step prune --min-age=1d`. A forge that gives no answer (no login, no network, a limit of 15 s) never gives a leftover: the row says "not checked".

The agents follow the rules of the observer:

- An agent that works (`working`, `blocked`, `unknown`), or an agent in the focused workspace, keeps the worktree.
- An idle agent (`idle` or `done`) does not keep a worktree with a proof of the end: a finished pull request, or a merged branch with its own commits. The deletion closes the agent first, and gives the command that resumes it, for example `claude --resume <session>`.
- An idle agent keeps a worktree without a proof of the end: an old worktree, or a merged branch without own commit.
- An open pull request keeps the worktree, with or without an agent.

These rules give the verdict and the group. `Enter` can still delete a kept worktree with an agent: after the question, the deletion closes its agents, also an agent that works. A worktree with changes that are not committed stays, and its agents too.

### The forges

| Forge | Merged, push | Pull requests |
|-------|-------------------|---------------|
| GitHub | yes | yes, with `gh` |
| GitLab | yes | yes, with `glab` |
| Gitea, Forgejo, Codeberg | yes | experimental, with `tea` |
| Azure DevOps | yes | experimental, with `az` |
| Other forges | yes | no |

Experimental: the backend never ran with the real CLI. Its tests used the public API of the forge, through a script that plays the CLI. worktrunk also marks Gitea and Azure DevOps as experimental.

The forge comes from the host of `origin`: a host with github, gitlab, gitea, forgejo or codeberg in its name, or Azure DevOps. For a self-hosted forge with another name, give its platform to worktrunk, in `~/.config/worktrunk/config.toml`:

```toml
[projects."git.company.example/*"]
forge.platform = "gitlab"
```

An ssh alias of a host (`Host gitlab-work` in `~/.ssh/config`) gives the real host with `ssh -G`. The CLI of the forge keeps the login of each host: `gh auth login`, `glab auth login --hostname <host>`, `tea logins add --url https://<host>`, or `az login`. A public project on gitlab.com needs no login. Tested with glab 1.128.

On Gitea, the plugin sees fewer pull requests than on Forgejo:

- Forgejo filters the pull requests by their branch: the plugin sees all the pull requests of a branch.
- Gitea has no such filter. The plugin reads the open pull requests of the repository (250 at most), then one pull request of the branch into the default branch. A finished pull request into another branch stays unknown.

Gitea and Forgejo give the commit of the branch now as the head of a finished pull request. Thus the plugin reads the commits of each finished pull request, and looks for the local commit in this list.

On Azure DevOps, only the last commit of a finished pull request proves its end. The plugin never lets `az` install its extension `azure-devops`: install it first.

### How the checks run

```mermaid
sequenceDiagram
    actor User
    participant Popup as Popup cleaner
    participant fzf
    participant Threads as 8 check threads
    User->>Popup: prefix+shift+c
    Popup->>Popup: list the worktrees (herdr, git)
    Popup->>fzf: the rows, with spinners
    Popup->>Threads: start the checks
    loop each result
        Threads->>Threads: git status, wt, git, forge
        Threads->>Popup: write the state file
        Popup->>fzf: reload, through the socket of fzf
    end
    User->>fzf: Enter or ctrl-a
    fzf->>Popup: the choice
    Popup->>User: the question (popup confirm)
```

- The list shows before any check. One call to wt (30 s at most) tells if each worktree is merged, and gives the forge of a repository, with the forge config of worktrunk.
- `every(0.1)` of fzf turns the spinners without a process. The cursor stays on its worktree when the list reloads.
- After a question, the list comes back with the results of the last checks. A failed check runs again.
- With `fetch_before_check = true`, the cleaner fetches `origin` first. Off by default: a fetch can ask the ssh agent (for example 1Password) for a key.

From a shell, `clean` opens the same popup for one repository, and `list-stale` prints the old worktrees without pull request:

```sh
bin/herdr-worktrunk clean [<folder of a repository>]
bin/herdr-worktrunk list-stale <folder of the repository>
```

## The observer

The plugin starts an observer with herdr. Every 2 seconds, it reads the state of herdr:

1. **The pane follows its agent.** An agent that enters another checkout of the same repository moves to the workspace of this checkout, for example after `/worktrunk:wt-switch-create`. A new workspace with only one shell gets the pane of the agent in place of this shell. If the pane of the agent is the last pane of its old workspace, the observer first opens a shell there: the workspace of a main checkout and the workspace of a worktree stay. The workspace of a worktree closes only after the removal of the worktree.
2. **The workspace of a removed worktree closes**, if no agent works in it.
3. **The worktrees of the finished work go away**, with `prune_merged = true`. Every 5 minutes, a thread checks the repositories of the herdr workspaces: the finished pull requests, and the branches in the default branch.
4. **The worktrees to clean**, with `stale_days = <days>`: when a worktree has no pull request and no activity for `stale_days` days, a herdr notification names it. Open the cleaner to delete it. The thread names a worktree again only after `stale_days` days. A worktree where an idle agent waits counts too: the notification tells it, and the cleaner shows it in the group Waiting. The check needs a forge with a backend, or no remote `origin`.

<details>
<summary>The rules of <code>prune_merged</code></summary>

The thread removes the worktree of a branch only if the branch has no open pull request, if the default branch does not contain the local commit, and if a merged or closed pull request contains the local commit (its last commit, or a later commit after "Update branch" on GitHub). The forge keeps each local commit: in the default branch after a merge, and with the pull request after a close. After the removal of a closed pull request, the log gives the command that gets the branch back:

- GitHub: `git fetch origin pull/<number>/head:<branch>`.
- GitLab: `git fetch origin <commit>:refs/heads/<branch>`. GitLab deletes the ref of a merge request 14 days after its close, but keeps its commits.
- Gitea and Forgejo: `git fetch origin pull/<number>/head:<branch>`.
- Azure DevOps: `git branch <branch> <commit> || git fetch origin <commit>:refs/heads/<branch>`. git keeps the local commit until its next `git gc`.

The agents of a finished worktree:

- If all its agents are `idle` or `done`, the thread closes their panes, then removes the worktree. The log and a herdr notification give the command that resumes each conversation, for example `claude --resume <session>`.
- If an agent is `working`, `blocked` or `unknown`, or if its workspace has the focus, the thread keeps the worktree, and tries again at the next pass. The log tells it once. For this message, the thread asks the forge also about a worktree where an agent works.

The thread also removes the worktree of a branch that the default branch contains (the local branch, or the branch of `origin`). The branch has a finished pull request, or it was never pushed and has no pull request. The thread applies the rule of the cleaner:

- With its own commits, the worktree goes at once, for example after a merge commit, or after `wt merge --no-remove` without a pull request. Idle agents close first.
- Without its own commit, the worktree is new or unused. It goes only without agent, after 1 day without activity.

A repository without the remote `origin` has no pull request: only this rule applies to it. A pushed branch without a pull request, for example `develop`, stays: the notification of the worktrees to clean and the cleaner show it. The thread finds a merge only in the history of git: a squash merge without a pull request stays for the cleaner.

The thread keeps a worktree with an open pull request, with changes that are not committed, or with a new commit after the check. It also keeps the main worktree, a detached worktree and a locked worktree, and ignores a pull request from a fork.

The thread removes the worktree of a finished pull request and its branch with `wt remove --force-delete`, never with `--force`. For a merged branch, it runs `wt remove` without `--force-delete`: wt deletes the branch only if it sees it merged. The thread runs no `git fetch`: the CLI of the forge uses its API. `list-merged` prints the worktrees of the finished pull requests and of the merged branches, without a removal:

```sh
bin/herdr-worktrunk list-merged <folder of the repository>
```

</details>

<details>
<summary>The limits of the observer</summary>

- The observer watches only the agents. A shell that changes its folder does not move.
- A pane moves only if the observer sees the same difference in 2 snapshots in a row. A moved pane gets a new pane ID: address an agent with its herdr name.
- A workspace with an agent stays open after the removal of its worktree, also with an idle agent. Close it with the herdr key `close_workspace`.
- `prune_merged` asks only the forge of the remote `origin`, with a backend (see [The forges](#the-forges)), and only when herdr runs. It stops a command of the forge after 1 minute, and a `git` command after 30 seconds.
- The observer never approves the hooks of a project (`--yes`). If a hook has no approval, run `wt config approvals add` in the repository.
- The observer writes each removal and each new error in `observer.log`, in the state folder of the plugin (by default `~/.local/state/herdr/plugins/herdr-worktrunk/`). Each removal also shows a herdr notification. An error of the forge for one branch keeps this branch only: the thread checks the other branches.

herdr runs `[[startup]]` when the server starts. The event `pane.agent_detected` and each action of the plugin also start the observer. A lock keeps one observer for each herdr server. herdr installs each version in a new folder, and runs no command of the plugin after an install or a link. Every 10 seconds, the observer asks herdr for the folder of the active version (`herdr plugin list --json`), and runs its binary if it is another binary: after an install, an update or a link, the observer changes its binary within about 12 seconds. A new binary runs only with its execute bit, and after 2 seconds without a change. The observer also writes the active version in `observer.binary`, for an older binary that reads only this file. Each `observe` command writes the path of its binary there too: if herdr does not answer, the observer runs this binary within 2 seconds. To test a development checkout, link it with `herdr plugin link`: the observer follows only the version that herdr gives. The observer reads `config.toml` when it starts: after a change, run `pkill -f 'herdr-worktrunk observe --run'`.

</details>

## Actions

| Action | Result |
|--------|--------|
| `herdr-worktrunk.pick` | Opens [the picker](#the-picker). |
| `herdr-worktrunk.clean` | Opens [the cleaner](#the-cleaner). |
| `herdr-worktrunk.remove` | Deletes the worktree of the focused workspace with `wt remove`, after a question. Then the focus goes to the main checkout. |
| `herdr-worktrunk.merge` | Merges the worktree of the focused workspace into the default branch with `wt merge`, then deletes it, after a question. A large popup shows the output of wt. |
| `herdr-worktrunk.restore` | Lists the last worktrees that the plugin removed, the newest first: `Enter` brings one back (see [Restore a worktree](#restore-a-worktree)). |

`remove` and `merge` refuse a workspace where an agent works. If an action cannot work, a small popup gives the reason. The question has 2 buttons: `[ Cancel ]` and `[ Delete ]` (or `[ Merge ]`). `←` `→` change the button, `Enter` presses it, `y` confirms, `Esc` cancels.

### Remove a worktree from another plugin

Another plugin (for example herdr-omnibar) asks its own question, then runs this command:

```sh
bin/herdr-worktrunk remove --path <folder of the worktree> [--close-agents]
```

The command opens no popup. It removes the worktree with the rules of the cleaner: a record for the action restore, `wt remove` first, then the agents and the workspace close.

- The path must be the root of a linked worktree: the command refuses a subfolder and the main checkout.
- Without `--close-agents`, an agent in the worktree stops the removal.
- With `--close-agents`, the idle agents close. An agent that works or waits for an answer stops the removal. Changes that are not committed also stop it.

The command prints the result on stdout, with the exit code 0. A failed close of the workspace after the removal is part of this message. If the removal does not start or fails, the command prints the error on stderr, with the exit code 1.

### Restore a worktree

![The popup restore: the last removed worktrees, and what comes back](docs/restore.gif)

Each removal of the plugin can come back: `Enter` and `ctrl-a` in the cleaner, the actions `remove` and `merge`, the command `remove --path`, and the observer. Before the removal, the plugin records the worktree in `removed.jsonl`, in the state folder:

- its repository, its folder, its branch, and the commit of its branch,
- its agents, with their sessions,
- the layout of its herdr workspace: the tabs and their labels, the splits of each tab, and the folder of each pane.

The file keeps the 20 last removals. A removal of wt (`wt remove`, `wt step prune`) by hand has no record.

The action `restore` lists the records, the newest first, with the style of the cleaner. The preview tells what comes back. `Enter` brings back the chosen worktree:

1. If the branch is gone, it creates the branch again on its commit. The commit must still be in the local repository. After the close of a pull request, the popup gives the command that gets the branch back from the forge.
2. `wt switch` creates the worktree again. Its hooks run, and they open the herdr workspace.
3. The same tabs and splits come back, with a shell in the same folder. A folder that git does not keep gives the folder of the worktree.
4. Each agent comes back in its pane, with its conversation: `claude --resume <session>` or `codex resume <session>`.

After `Enter`, the list closes, and a small popup shows each step, then the summary. A program that ran in a pane stops at the removal, and a file that an editor did not save is lost: they do not come back.

The observer keeps a restored worktree for 1 day, while its branch keeps the restored commit (`restored.jsonl`, in the state folder). Else it removes a finished worktree again at its next pass.

A deletion of the cleaner runs `wt remove` first, then closes the agents and the workspace. Thus a popup in the workspace of the worktree closes only at the end. If wt refuses the removal, nothing closes.

## Configuration

`config.toml` in the config folder of the plugin (`herdr plugin config-dir herdr-worktrunk`):

```toml
# Start the observer (default: true).
observe = true

# The observer removes the worktree of each merged or closed pull request, and of each branch in
# the default branch (default: false).
# Needs gh (GitHub), glab (GitLab), tea (Gitea, Forgejo) or az (Azure DevOps).
prune_merged = false

# A notification names each worktree without pull request and without change for this number of
# days (default: 0, off). Needs prune_merged = true. The cleaner uses 7 days if it is 0.
stale_days = 0

# The size of the picker, the cleaner and the merger: "default" (the size of herdr-bar,
# 74 % × 62 % of the window) or "big" (90 % × 80 %).
popup_size = "default"

# The cleaner fetches origin before its checks (default: false). The fetch can ask the ssh agent
# for a key.
fetch_before_check = false
```

The plugin reads only the top-level keys `observe`, `prune_merged`, `stale_days`, `popup_size` and `fetch_before_check`.

### Colors

The popups take the colors of the herdr theme, like herdr-omnibar. herdr gives no color to its plugins: the plugin reads `[theme]` and `[ui] accent` in the config of herdr (`HERDR_CONFIG_PATH`, else `~/.config/herdr/config.toml`). It builds the palette with the rules of herdr: the theme `name` (catppuccin by default), `dark_name` and `light_name` with `auto_switch`, `[theme.custom]`, then `[theme.custom.dark]` or `[theme.custom.light]`. With the theme `terminal`, the popups use the ANSI colors of the terminal, and fixed greys for the secondary text, the rules and the selected row. Each popup reads the config when it opens: after a change of theme, the next popup has the new colors.

With `auto_switch`, herdr asks the terminal for its appearance (dark or light), but the plugin asks macOS. If the appearance of the terminal differs from the appearance of macOS, the popups can use the other theme of the pair. On Linux, the plugin takes the dark theme. A key with a wrong type in the config of herdr stays without effect.

## Requirements

- herdr 0.9.0 or later, on macOS or Linux.
- worktrunk (`wt`) and git on the `PATH` of the herdr server.
- For the commands that resume an agent, and for the restore of its conversation: the herdr integration of the agent, for example `herdr integration install claude`. It gives herdr the session of the agent.
- [fzf](https://github.com/junegunn/fzf) 0.73 or later (tested with 0.74): the popups use its events `every` and `load`, its server `--listen`, and its options `--footer`, `--ghost` and `--gutter`.
- For the pull requests on GitHub: [gh](https://cli.github.com) with a login (`gh auth login`).
- For the merge requests on GitLab: [glab](https://gitlab.com/gitlab-org/cli) with a login (`glab auth login`). A public project on gitlab.com needs no login. Tested with glab 1.128.
- For the pull requests on Gitea and Forgejo (experimental): [tea](https://gitea.com/gitea/tea) 0.16 or later (its command `api`), with a login for each host (`tea logins add`).
- For the pull requests on Azure DevOps (experimental): the [Azure CLI](https://learn.microsoft.com/cli/azure/) with its extension `azure-devops` (`az extension add --name azure-devops`), and a login (`az login`, or `az devops login` with a personal access token).

## Installation

Install a release: give its tag, from the [releases](https://github.com/owpac/herdr-worktrunk/releases) page.

```sh
herdr plugin install owpac/herdr-worktrunk --ref <tag>
```

The install downloads the release binary for your machine, and checks it with the `SHA256SUMS` file of the release. Without a binary for your machine, the install builds it with cargo (Rust 1.89 or later). Without `--ref`, herdr installs the last commit of `main`. If this commit is not a release commit, the install builds with cargo.

## Keybindings

Add `[[keys.command]]` entries to `~/.config/herdr/config.toml`, then run `herdr server reload-config`. To replace the worktree keys of herdr, unset them:

```toml
[keys]
new_worktree = ""
remove_worktree = ""

[[keys.command]]
key = "prefix+shift+g"
type = "plugin_action"
command = "herdr-worktrunk.pick"
description = "pick or create a worktree (wt)"

[[keys.command]]
key = "prefix+shift+x"
type = "plugin_action"
command = "herdr-worktrunk.remove"
description = "remove the worktree of the workspace (wt)"

[[keys.command]]
key = "prefix+shift+m"
type = "plugin_action"
command = "herdr-worktrunk.merge"
description = "merge the worktree of the workspace (wt)"

[[keys.command]]
key = "prefix+shift+c"
type = "plugin_action"
command = "herdr-worktrunk.clean"
description = "clean the worktrees (wt)"

[[keys.command]]
key = "prefix+z"
type = "plugin_action"
command = "herdr-worktrunk.restore"
description = "restore a removed worktree (wt)"
```

## Rules for the agents

Your agents do not know the plugin. Copy these rules into their `AGENTS.md` or `CLAUDE.md`:

```markdown
## Worktrees in herdr

- In herdr (`HERDR_ENV=1`), run `herdr --skill` before you control herdr. Obey its output.
- worktrunk (`wt`) creates and removes each git worktree. In herdr, 1 worktree = 1 workspace.
- Before you change code, create a worktree for the task: `wt switch --create <branch>`. Then work in this worktree. In Claude Code, use `/worktrunk:wt-switch-create <branch>`.
- Give each agent that changes code its own worktree.
- Keep the worktree after you open its pull request. The plugin herdr-worktrunk removes it when the pull request is merged.
- Without a pull request, run `wt merge --no-remove`. The agent keeps its folder. The plugin removes the worktree when the agent is idle.
- Do not run `wt step prune`: it ignores the agents in the other worktrees.
- Address another agent with its herdr name. Its pane ID changes when its pane moves to another workspace.

To start an agent in its own worktree:

1. Run `wt switch --create <branch> --no-cd --format json`. The JSON gives the `path`.
2. Run `herdr worktree open --cwd <main checkout> --path <path> --no-focus`. The JSON gives `root_pane.pane_id`.
3. Start the agent in this pane.
```

The observer removes the merged worktrees with `prune_merged = true`. If `prune_merged` is `false`, the cleaner shows them in the group To delete.

## Development

```sh
git clone https://github.com/owpac/herdr-worktrunk
cd herdr-worktrunk
mise install                                         # Rust and shellcheck of mise.toml
HERDR_WORKTRUNK_BUILD=source sh scripts/install.sh   # build bin/herdr-worktrunk with cargo
herdr plugin link "$PWD"
bin/herdr-worktrunk observe                          # give the binary of the link to the observer
```

`herdr plugin link` does not run the build step: run `scripts/install.sh` again after each change. The checks of the CI:

```sh
cargo fmt --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
shellcheck scripts/*.sh docs/make-images .github/actions/release-build/*.sh
```

The images of this README come from `docs/make-images`: it makes a demo repository, then records the popups with [VHS](https://github.com/charmbracelet/vhs).

## Release

A release comes from the pull request "chore: release YYYY.M.N". The version is `YYYY.M.N`: the month in UTC, and the number of the release in this month (for example `2026.11.1`). The month has no leading zero, because Cargo and herdr read the version as SemVer.

The reusable workflows of [owpac/actions](https://github.com/owpac/actions) do the release. The workflows `release-pr`, `release-merge` and `release` of this repository call them at a pinned commit.

1. After each push on `main`, and each day, the workflow `release-pr` looks for commits after the last release. If it finds commits, it writes the next version in `VERSION`, `herdr-plugin.toml`, `Cargo.toml` and `Cargo.lock`. [git-cliff](https://git-cliff.org) writes all of `CHANGELOG.md` again, from the release tags and the conventional commits.
2. The workflow pushes the branch `release`, and opens or updates its pull request.
3. In this pull request, the workflow `release` builds the binaries for Linux and macOS (`x86_64` and `aarch64`) with the action `.github/actions/release-build`. It writes `SHA256SUMS`, and keeps these files as a candidate. A commit that changes only the documentation keeps the candidate, with no new build.
4. Merge this pull request to release, or let the workflow `release-merge` merge it each day at 19:00 UTC. `release-merge` merges only if all the checks pass and if the pull request is on the head of `main`. To stop the releases, convert the pull request to a draft. `main` gets the version: the marketplace of herdr.dev shows it.

   Merge the pull request yourself only when it is on the head of `main`. If `main` has a newer commit, wait for `release-pr`: it updates the pull request. If not, the release commit gets a different key, and the release finds no candidate.
5. The workflow `release` pushes the tag on the release commit, with the token of the App. Then it publishes the files of the candidate in the GitHub release of the tag, with no new build.

If a release does not complete, read [Recover a failed release](https://github.com/owpac/actions#recover-a-failed-release) of owpac/actions.

Install a tag, not a commit of `main`: `herdr plugin install owpac/herdr-worktrunk --ref 2026.11.1`. A commit of `main` after the last release has no release binary, so `scripts/install.sh` builds with cargo.

The workflows `release-pr` and `release-merge` use the token of a GitHub App. A push, a pull request or a merge of `GITHUB_TOKEN` starts no workflow: the checks of the pull request and the workflow `release` do not start.

The workflow `release` pushes the tag with the token of the App. GitHub refuses a tag of `GITHUB_TOKEN` if a commit on `main` after the release commit changes a workflow file. See [GitHub refuses the tag](https://github.com/owpac/actions#github-refuses-the-tag) of owpac/actions.

The repository needs:

- the variable `RELEASE_APP_CLIENT_ID`: the client ID of the App,
- the secret `RELEASE_APP_PRIVATE_KEY`: a private key of the App.

The App has the permissions Contents, Pull requests and Workflows (read and write), and an installation on the repository. Without the permission Workflows, the workflow `release` stops before the tag.

## Credits

- The behavior of the actions comes from [devashish2203/herdr-worktrunk](https://github.com/devashish2203/herdr-worktrunk) (MIT), a bash plugin for the same purpose. This plugin is a new implementation in Rust, with the observer.
- The design of the popups comes from [herdr-bar](https://github.com/jeffarese/herdr-bar) and [herdr-newtab-plus](https://github.com/jeffarese/herdr-newtab-plus).

## License

[MIT](LICENSE)
