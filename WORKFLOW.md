# Workflow for parallel chats

Several AI chats work on related parts of the CAM/SCAM effort at the same time.
This file is the shared set of conventions. Every chat follows it; the person
running the chats (the user) is the only one who runs commands, commits and pushes.

## 0. Quick start for a new chat

Read this file, then `STATUS.md` and the newest handoff for your workstream (section 2). In short:
- **Machines:** John's laptop (zsh/bash; `local_env.sh` gives `to_derecho`, `to_izumi`,
  `from_derecho`, `chk`, `fixpaste`), Derecho and Izumi (tmux session `scam` via `scamtmux`;
  windows are tcsh or bash; `scam_env.csh` / `hpc_env.sh` set the shared variables).
- **Commands you give** work in tcsh and bash (section 3), use `$WB`, `$SCR`, `$SIMA`, ... from
  `paths.list` or absolute paths, one step per turn with the expected output; builds only through
  `qcmd` (Derecho) or batch jobs (Izumi); John runs everything that pushes, tags or writes baselines.
- **Files you hand over:** a unique name and an md5. They reach the HPC side by `wb_drop` on a laptop
  that can push (then `$WB/drop/<file>` after `git -C $WB pull`) or `to_derecho` (lands in `~/inbox`).
- **Live dashboard** (section 3b): keep your task card, work log, jobs and test ids current yourself.
- **End of a session:** propose the STATUS.md row update (and a handoff for larger transitions) as a
  patch (section 4).

## 1. One chat per workstream

- Each workstream has exactly one row in `STATUS.md` and one chat (in the
  claude.ai Project for this work). Start a new chat for a workstream only when
  the old one is finished or too long, and hand off explicitly (section 4).
- **Routing rule.** If something comes up that belongs to another workstream,
  the current chat does not do it. It writes a short note for that workstream
  (what was found, where, why it matters) under that row's "Inbox" in
  `STATUS.md`, or as a comment on its GitHub issue, and returns to its own task.

## 2. Start of a chat

1. Read `STATUS.md` (and the latest handoff named there) from
   `https://raw.githubusercontent.com/jtruesdal/workbench/main/STATUS.md`.
2. Confirm with the user: workstream, machine (Derecho/Izumi), checkout and branch.
3. Clear that workstream's Inbox items or decide when to handle them.

## 3. Working conventions

- **Shell:** login shell is tcsh. `source ~/workbench/scam_env.csh` in each shell or
  tmux window for the aliases (`scampy`, `scamtmux`, `fixpaste`), `PBS_ACCOUNT` and
  interactive shortcuts. In tcsh: `set` is shell-only, `setenv` is exported; `!` is
  special even in single quotes; redirect with `>&`.
- **Shared variables:** `paths.list` names the common places once (`$WB`, `$INBOX`, `$SCR`,
  `$CASES`, `$COLL`, `$CAMROOT`, `$SIMA`, `$SIMAHOMME`, `$UNIFY`, ...), with a value per machine.
  tcsh gets them from `scam_env.csh`, bash (Derecho/Izumi windows) from `hpc_env.sh` (add
  `source ~/workbench/hpc_env.sh` to `~/.bashrc`); both **export** them, so they also work in
  `bash -c`, scripts and batch jobs. To add one, edit `paths.list`, commit, pull, re-source.
- **Files from the chats:** patches and scripts go through the workbench `drop/` folder, not a
  laptop's Downloads: on the laptop that downloaded them, `scripts/wb_drop ~/Downloads/<file>`
  (copies, commits, pushes, prints the md5); on Derecho/Izumi, `git -C $WB pull --ff-only` and use
  `$WB/drop/<file>`. Chats write their commands with `$WB/drop/<file>` paths.
- **Commands that work in either shell:** commands from a chat use only these shared variables
  or absolute paths (`git -C <path>`, never "cd there first"), and nothing shell-specific
  inline: no variable assignments (`X=...` / `set X = ...`), no loops, no `2>&1` or `>&`, no
  `$(...)` (backquotes work in both). Anything needing those goes in a script run with
  `bash script.sh`, or inside `bash -c '...'`. The older tcsh `set` shortcuts (`TD`, `CC`, `PR`,
  ...) are interactive conveniences only and are not used in chat commands.
- **Files, then run:** anything longer than a line or two is delivered in two steps:
  (1) `cat > ~/ss_tools/NAME << EOF` ... `EOF` to write the file (unquoted `EOF`; no `$`,
  backslash or `!` in the body), then (2) a separate short command that runs it, with the
  expected output stated. Larger payloads go as a file copied from the laptop
  (`to_derecho`/`to_izumi`), or as base64 with a checksum check before running.
  Keep single command lines short; long ones overflow the terminal.
- **Unique file names:** every file handed over for download gets a name not used
  before in any chat (a version or date suffix: `fastroot_v3.tar.gz`,
  `workbench_cleanup_rule_2026-11-16.patch`). The Mac renames a repeated download to
  `name (1).ext`, so a reused name can send the old file. State the file's md5 (or
  another checksum) and have it checked on arrival.
- **One step at a time:** one command block per turn, with the expected output
  stated; wait for the result before the next step. Read-only investigation
  first, until a plan is agreed.
- **Git:** `git --no-pager -C $CAMROOT ...`. The AI never pushes, tags or writes
  official baselines; it may prepare commit messages and patches. Patches are
  checked with `git apply --check` against the pushed branch before handing over.
- **Builds:** never on a login node. Derecho: `qcmd`, **always in the background with a log
  file**, never attached to the terminal (a Ctrl-C, a closed window or a dropped connection cancels
  an attached `qcmd` job): `$WB/scripts/qbg <name> <walltime> <command> ...` (premium; prints the
  log path, `$SCR/qbg_logs/<name>.<time>.log`; follow with `tail -f`). Give the log path and what
  its last lines should say. Test suites get 5 h. Izumi: a batch job (`echo "cmd" | qsub ...`),
  no additional interactive jobs.
- **Jobs:** all Derecho jobs and tests run at `job_priority=premium` (`./xmlchange JOB_PRIORITY=premium` before submitting; Derecho refuses to change it with `qalter`, so a queued job must be deleted and resubmitted).
  Keep walltimes realistic; long requests wait behind reservations. Short test runs get a short
  request (`./xmlchange JOB_WALLCLOCK_TIME=00:15:00 --subgroup case.test` for a few-minute run): short
  jobs backfill much sooner. Set priority and walltime right before `case.submit`; a CIME case reset
  (rebuilding a test case) clears both. A queued job's walltime can be lowered with
  `qalter -l walltime=...`.
- **AI sandbox:** the AI keeps its own clone of the relevant branches, dry-runs
  edits and scripts there, and answers code questions from it instead of asking
  the user to run lookups.
- **Clean up as you go:** every chat keeps track of the directories it creates
  (checkouts, test roots, scratch copies, tar backups, case directories) and, once
  their work is finished (tagged, merged, superseded), removes them rather than leaving
  them for later. Before removing anything: `scripts/clean_check.sh PATH...`
  (read-only: size; for Git checkouts uncommitted changes, commits on no remote, stashes).
  For checkouts marked `KEEP?`, `scripts/keep_inspect.sh` shows whether each local-only
  commit already exists remotely under another hash; anything genuinely local is saved
  with `scripts/archive_local.sh <dir>/archive_patches_YYYY-MM-DD CHECKOUT...` (patches and
  diffs, a few kB instead of GB) before the checkout is deleted. A directory worth
  keeping only for a few changes is better kept as a patch. Directories belonging to
  another workstream are not removed: note them in that row's Inbox instead.

## 3b. Live work dashboard

The dashboard (https://claude.ai/artifact/DxGoMeayCYyjPbcsQCVh9D, private to John) shows every task and job
across the chats, live. **Each chat keeps its own cards current on its own**, using the Artifact tool's
database actions (`write_db` / `read_db` on that url); no patch or push is involved.

- **Tasks** (`tasks/<id>`, id = the STATUS.md row name, e.g. `stormspeed-unify`): `title`, `summary` (the
  task in one line), `previous`, `current`, `next` (one line each, about 150 characters at most), `state`
  (`active`, `waiting`, `blocked`, `idle`, `done`), `machine`, `branch`, `chat`, `updated` (ISO time), and
  `commands`: the commands waiting for John, each `{cmd, purpose, expect}`; clear them once run.
- **Parallel tasks:** when work inside a chat splits into threads that progress separately (a diagnosis
  waiting on jobs while a refactor goes on), add one card per thread with `parent` = the row's id and id
  `<row>-<short-name>`; set it to `done` when the thread ends.
- **Jobs:** register a job **when you give John the command that submits it**, without waiting for
  its job number: id `<machine>-<testid>-<short>` (e.g. `derecho-sima8a-ers`), `state` `pending`,
  `machine`, `task` (card id), `testid`, `test` (a distinctive part of the case name, e.g. the
  testmods suffix, so `CASE` lines can be matched), `check_cmd`, `updated`. The job number then
  arrives by itself: `wb_jobs` reports the ids CIME recorded for each test id's cases (`CASE`
  lines), and the dashboard's paste box fills them in, registering any job no chat had registered
  (task "unassigned"). If you see a job number in pasted output first, add it yourself (`jobid`).
  When results are read, set `state` `analyzed` and `result` (`PASS`/`FAIL` or a few words).
- **Test ids** (`testids/<testid>`, e.g. `testids/sima9a`): register each test id when you hand over the
  command that creates it, with `summary` (one line: what it tests and what result is expected),
  `task` (card id), `machine`, `state` `active`, `updated`. Set `state` `done` (and say the verdict in
  `summary`) once its results are read. The dashboard lists active test ids alphabetically, with
  their job status; test ids that appear only on jobs show as "no summary yet".
- **Work log** (`log/<id>`, id `<card-prefix>-<yyyymmdd>-<hhmm>`): one entry per finished step or
  result, `{task: <card id>, time: <ISO time with offset>, text: <one or two sentences>, jobs: <machine and
  job ids or test ids, if any>}`. It is the timestamped summary of the work on each task, Derecho and Izumi
  jobs included; the dashboard shows it under each card, newest first.
- **When to write:** at the start of a session (`state` active, `current`), after each step (lines and
  `commands`, plus a log entry), on every job submitted or analyzed, and at the end (`state`, `next`).
- **Job states from the machines:** `scripts/wb_jobs` on Derecho or Izumi prints the queue, recent
  `cs.status` results and the job ids of those cases; John pastes its output into the dashboard's box,
  which fills in job ids and marks jobs queued, running, or finished (ready to analyze). A chat that sees `qstat` or `cs.status` output updates the jobs itself.
- **Checkpoints:** the STATUS.md row is written from the card, so the two agree; the dashboard is the live
  view, STATUS.md and the handoffs the durable record.

## 4. End of a chat, or a hand-off

- Update the workstream's row in `STATUS.md`: state, next step, open questions.
- For larger transitions write `handoffs/YYYY-MM-DD_<workstream>.md`: what was
  done, what is uncommitted where, what is running, decisions, next steps.
- Clean up: list the directories this chat created; remove the finished ones (after
  `clean_check.sh`, and `archive_local.sh` for local-only work); name the ones kept, and
  why, in the row or the handoff.
- The user commits and pushes; the next chat reads it from GitHub.

## 4b. Evening checkpoint and morning check

**Evening**, in each chat with work in flight:

> We're breaking for the night. Prepare a checkpoint patch for the workbench: update this
> workstream's STATUS.md row (state, what's running, next steps) and `checks/<workstream>.sh`
> with read-only commands for everything we're waiting on (cs.status paths, expected results).
> Add a handoff only if the state changed a lot.

Apply the patches (one `git apply` each), commit and push once.

**How the chat delivers its checkpoint** (same in every chat). A checkpoint changes only the
chat's own `STATUS.md` row, appends its Inbox notes, and adds or edits its own files
(`checks/<workstream>.sh`, `handoffs/...`). The chat makes the patch against the current `main`,
checks it with `git apply --check`, presents it as `<workstream>_checkpoint_YYYY-MM-DD.patch` and
gives its md5. Workbench commits are made only on Derecho. Then, for each patch:

1. Laptop: `to_derecho ~/Downloads/<patch>` (lands in `~/inbox`; the md5 must match the chat's).
2. Derecho:
   ```
   git --no-pager -C ~/workbench pull --ff-only
   git --no-pager -C ~/workbench apply ~/inbox/<patch>
   git -C ~/workbench add -A
   git -C ~/workbench commit -q -m "<workstream>: checkpoint YYYY-MM-DD"
   git --no-pager -C ~/workbench log --oneline -3
   ```
3. After the last workbench commit of the evening, push once: `git -C ~/workbench push`.

Apply each patch with its own `apply` command. If one fails because another chat changed the same
or a neighbouring line of `STATUS.md` (the patch's context lines include the rows next to its own),
tell that chat; it regenerates its patch against the current `main`.

**Morning**, from the laptop: `wbcheck` (both machines, or `wbcheck izumi`). It pulls the
workbench on each machine and runs every `checks/*.sh`. Paste a workstream's section into its
chat:

> Good morning. Here is this morning's wbcheck output for this workstream: <paste>. Where do we stand,
> and what's next?

## 5. Persistent environment

- **tmux:** always log in to the same Derecho login node (e.g.
  `ssh derecho3.hpc.ucar.edu`) and run `scamtmux` (alias for
  `tmux new -A -s scam`: attach if it exists, else create). Sessions live on one
  login node only. To find a lost session:
  `foreach n (1 2 3 4 5 6 7 8)` / `ssh -o BatchMode=yes derecho$n tmux ls` / `end`.
  Useful keys: `Ctrl-b d` detach, `Ctrl-b c` new window, `Ctrl-b [` scroll (`q` exits).
  `~/.tmux.conf`: `set -g mouse on`, `set -g history-limit 50000`.
- **Python:** `conda env create -f ~/workbench/environment.yml` once per machine,
  then `scampy` (alias for `conda activate scamppe`). Do not mix with
  `module load python`; if conda fails with "No module named encodings",
  `unsetenv PYTHONHOME PYTHONPATH`.
- **Laptop (the middle man for file transfers):** macOS, bash or zsh (`echo $SHELL`).
  Add `source ~/workbench/local_env.sh` to `~/.bash_profile` (bash on macOS) or
  `~/.zshrc` (zsh). SSH: if `~/.ssh/config` already has `Host derecho`/`Host izumi`
  entries, keep them and only add what `ssh_config.example` has that they lack
  (`User jet`, connection sharing via `ControlMaster`/`ControlPersist`, keep-alives);
  otherwise copy the example in. Always use the aliases (`derecho:`, `izumi:`), not
  full host names, so `User jet` applies. A separate alias pinned to one login node
  (e.g. `Host dtmux` -> `derecho3.hpc.ucar.edu`) is for the tmux session. Then:
  `to_derecho FILE... [-d DIR]` / `to_izumi ...` (copy, then print md5 to compare),
  `from_derecho PATH`, `latest` (newest downloads), `chk FILE` (md5).
  To push from a laptop (needed for `scripts/wb_drop`): set the git identity once
  (`git config --global user.name ...`, `user.email ...`, the same as on Derecho:
  `git -C $WB log -1 --format='%an <%ae>'`) and give git GitHub access (`gh auth login`, HTTPS,
  "authenticate Git"; or an SSH key registered with GitHub and the workbench remote switched to
  `git@github.com:jtruesdal/workbench.git`). A laptop without this can still `to_derecho`.
- **Stuck paste mode:** if pasted text arrives wrapped in `00~ ... 01~` (or
  `^[[200~ ... ^[[201~`), the terminal's bracketed-paste mode was left on, usually
  by a remote program that ended abruptly. Run `fixpaste` in that shell (defined
  on the laptop by `local_env.sh` and on Derecho/Izumi by `scam_env.csh`), or
  `printf '\033[?2004l'`, then paste again.
- **Shells:** zsh on the laptop; tcsh or bash windows on Derecho/Izumi. Chat commands for the
  HPC side work in both (see "Commands that work in either shell"); laptop commands are zsh/bash.
- **Machine notes:**
  - Izumi PIO is built without netCDF-4 type support: files with `int64`
    variables fail to open (error -45). The Izumi ERA5 nudging copy has
    `TimeStamp` removed (originals in `.../L32_orig`).
  - Izumi network/login is unstable since the router change: run long work as batch jobs.
