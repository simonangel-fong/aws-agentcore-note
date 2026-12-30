# AgentCore Harness - Interative Shell

[Back](../../README.md)

- [AgentCore Harness - Interative Shell](#agentcore-harness---interative-shell)
  - [Interactive shells (terminals)](#interactive-shells-terminals)
  - [Lab: Interactive shells](#lab-interactive-shells)

---

## Interactive shells (terminals)

- `interactive shell`
  - gives a **Bash terminal** inside the **harness session** running in AWS **over WebSocket**.
    - can inspect files, run programs, and debug the environment.
  - establishes a **WebSocket connection** to an **interactive shell process** in the `microVM` that runs your **harness session**. 
    - The connection uses **binary frames** to **stream terminal input and output** in both **directions**.

- Open a Harness shell with the AgentCore CLI

```sh
agentcore harness shell \
  --id <harness-id> \
  --qualifier DEFAULT \
  --session-id <runtime-session-id> \
  --region us-west-2
```

- use cases:  
  - **Interactive debugging**:
    - **Inspect** installed packages, files, processes, and environment configuration in the same environment as the harness agent.
  
  - **Custom environment validation**:
    - For a harness with a custom container, verify installed dependencies and filesystem mounts from inside that container.

  - **Coding agent terminal access**
    - Provide a persistent execution environment for coding agents that need to create files, run tests, inspect output, and iterate.

  - **Long-running processes**
    - Start a process, detach from the WebSocket, and reconnect later to check progress or provide input.

---

## Lab: Interactive shells

- Create a harness

```sh
cd agentcore-cli

# create project
agentcore create --name HarnessShellProject --skip-git
cd HarnessShellProject

# add harness
agentcore add harness --name ShellLab

# deploy
agentcore deploy --region us-east-1
```

- Set the harness ID and session ID

```sh
# get harness id
HARNESS_ID="$(aws bedrock-agentcore-control list-harnesses \
  --region us-east-1 \
  --query "harnesses[?harnessName=='HarnessShellProject_default_ShellLab'].harnessId | [0]" \
  --output text)"

# create session id
SESSION_ID="$(uuidgen)"

echo "$HARNESS_ID $SESSION_ID"
```

- Ask the agent to create a file

```sh
agentcore invoke --harness ShellLab  \
  --session-id "$SESSION_ID"  \
  --prompt "Create the file /tmp/note.txt with the text: written by the agent"

  # "transcript": [
  #   {
  #     "kind": "user",
  #     "text": "Create the file /tmp/note.txt with the text: written by the agent"
  #   },
  #   {
  #     "kind": "tool",
  #     "toolUseId": "tooluse_KL6L1QqIkGJMC20uTmEFDV",
  #     "name": "write",
  #     "input": "{\"path\":\"/tmp/note.txt\",\"content\":\"written by the agent\"}",
  #     "status": "success",
  #     "result": "Wrote 1 lines to /tmp/note.txt."
  #   },
  #   {
  #     "kind": "text",
  #     "text": "I created `/tmp/note.txt` with the text \"written by the agent\". I didn't read the file back to check it.",
  #     "streaming": false
  #   }
  # ]

```

- Open a shell in the same session

```sh
agentcore harness shell   \
  --id "$HARNESS_ID"      \
  --qualifier DEFAULT     \
  --session-id "$SESSION_ID"  \
  --region us-east-1
```

![harness_shell](./img/harness_shell.png)

- Run in the **remote shell**:

```sh
# the agent's file is here
cat /tmp/note.txt
# written by the agent

# add a line for the agent to read later
printf '\nwritten from the shell\n' >> /tmp/note.txt

# set a variable and start a background process
export LAB=shell
(while true; do date >> /tmp/clock.log; sleep 5; done) &
```

- Detach and reconnect
  - Press `Ctrl+]` to detach. The remote shell **keeps running**.
  - Run the `To reconnect` command that the CLI printed when you connected. It includes the `--shell-id`.
  - Then check that the shell kept its state:

```sh
echo "$LAB"
# shell
tail -3 /tmp/clock.log
# Wed Dec 30 18:29:48 UTC 2026
# Wed Dec 30 18:29:53 UTC 2026
# Wed Dec 30 18:29:58 UTC 2026

# stop the background process, then close the shell
kill %1
exit
```

| Key                | Result                                |
| ------------------ | ------------------------------------- |
| `Ctrl+]`           | Detach. The shell keeps running       |
| `Ctrl+D` or `exit` | Close the shell. You cannot reconnect |

- Ask the agent to read the file. The answer should include both lines:

```sh
agentcore invoke --harness ShellLab  \
  --session-id "$SESSION_ID"  \
  --prompt "Show me the content of /tmp/note.txt"

  # "transcript": [
  #   {
  #     "kind": "user",
  #     "text": "Show me the content of /tmp/note.txt"
  #   },
  #   {
  #     "kind": "tool",
  #     "toolUseId": "tooluse_VXn3O8N8BrI69cty54tEtq",
  #     "name": "read",
  #     "input": "{\"path\":\"/tmp/note.txt\"}",
  #     "status": "success",
  #     "result": "     1\twritten by the agent\n     2\twritten from the shell"
  #   },
  #   {
  #     "kind": "reasoning",
  #     "text": "",
  #     "streaming": false
  #   },
  #   {
  #     "kind": "text",
  #     "text": "`/tmp/note.txt` contains two lines:\n\n```\nwritten by the agent\nwritten from the shell\n```\n\nThe second line, \"written from the shell\", isn't something I wrote. My write call only contained \"written by the agent\". Something else must have appended that line after my write, either another process or a shell command. I don't know what added it. I can restore the file to just the original line if you want.",
  #     "streaming": false
  #   }
  # ]

```

- reconnect to the same Harness shell

```sh
# shell id
SHELL_ID="0c5c80a5-962f-4e99-9c0d-0a0d5a179316"

agentcore harness shell   \
  --id "$HARNESS_ID"      \
  --qualifier DEFAULT     \
  --session-id "$SESSION_ID" \
  --shell-id "$SHELL_ID"  \
  --region us-east-1

# print env
printenv
# HISTCONTROL=ignoredups
# HISTSIZE=1000
# HOSTNAME=
# PWD=/home
# LOGNAME=root
# HOME=/root
# TERM=xterm
# LESSOPEN=||/usr/bin/lesspipe.sh %s
# USER=root
# SHLVL=1
# PATH=/opt/amazon/bin:/opt/amazon/python3.12/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
# MAIL=/var/spool/mail/root
# _=/usr/bin/printenv

whoami
# root

lsblk
# NAME MAJ:MIN RM   SIZE RO TYPE MOUNTPOINTS
# vda  254:0    0 279.5M  1 disk 
# vdb  254:16   0     1G  0 disk 
# vdc  254:32   0    10G  0 disk /var/lib/containerd

cat /etc/*-release
# Amazon Linux release 2023.12.20261219 (Amazon Linux)
# NAME="Amazon Linux"
# VERSION="2023"
# ID="amzn"
# ID_LIKE="fedora"
# VERSION_ID="2023"
# PLATFORM_ID="platform:al2023"
# PRETTY_NAME="Amazon Linux 2023.12.20261219"
# ANSI_COLOR="0;33"
# CPE_NAME="cpe:2.3:o:amazon:amazon_linux:2023"
# HOME_URL="https://aws.amazon.com/linux/amazon-linux-2023/"
# DOCUMENTATION_URL="https://docs.aws.amazon.com/linux/"
# SUPPORT_URL="https://aws.amazon.com/premiumsupport/"
# BUG_REPORT_URL="https://github.com/amazonlinux/amazon-linux-2023"
# VENDOR_NAME="AWS"
# VENDOR_URL="https://aws.amazon.com/"
# SUPPORT_END="2029-06-30"
# Amazon Linux release 2023.12.20261219 (Amazon Linux)

uname -m
# aarch64

exit

```

- Clean up

```sh
agentcore remove all --yes
agentcore deploy --yes
```
