# AgentCore - Harness Environment and filesystem

[Back](../../README.md)

- [AgentCore - Harness Environment and filesystem](#agentcore---harness-environment-and-filesystem)
  - [Environment and filesystem](#environment-and-filesystem)
    - [Run commands](#run-commands)
    - [Custom environment](#custom-environment)
    - [Set environment variables](#set-environment-variables)
    - [Filesystem](#filesystem)

---

## Environment and filesystem

- Every `harness session` runs in an **isolated** `microVM` with its **own filesystem and shell**. 

- `base environment`
  - the default `microVM` **runtime image** that comes **preloaded** with `Python` and `bash` plus a session filesystem and shell.

---

### Run commands

- Example: shell commands

```sh
# The harness ID is the part of the harness ARN after "harness/"
HARNESS_ID="<harness-id>"
SESSION_ID="$(uuidgen)"

# Install dependencies before the agent starts
agentcore harness exec \
  --id "$HARNESS_ID" \
  --session-id "$SESSION_ID" \
  --command "pip install pandas matplotlib"

# After the agent finishes, inspect what it created
agentcore harness exec \
  --id "$HARNESS_ID" \
  --session-id "$SESSION_ID" \
  --command "ls -la /tmp && cat /tmp/results.csv"
```
---

### Custom environment

- can custom environment using container images
- Container images **must** be built for the **linux/arm64 platform**.
- skip

---

### Set environment variables

```sh
agentcore add harness \
  --name MyHarness \
  --environment-variables '{"MY_API_URL":"https://api.example.com","LOG_LEVEL":"debug"}'

agentcore deploy
```

---

### Filesystem

- The harness **mounts persistent storage** at paths you specify. 
  - Files written to these mounts **survive session termination** and are visible to later invocations.

- supports three filesystem types:
- `Session storage`:
  - files **persist across stop and resume cycles** when you invoke with the same `runtimeSessionId`.

```sh
agentcore add harness \
  --name my_agent \
  --session-storage-path /mnt/data/
agentcore deploy
```

---

- `Amazon EFS access point`:
  - **Attach an Amazon EFS access point** ARN at a mount path under `/mnt`. 
  - Data persists in your account and **can be shared** with other harnesses or agent runtimes that mount the same access point.
  - It requires a VPC.

```sh
agentcore add harness \
  --name shared_tools \
  --network-mode VPC \
  --network-config '{"subnets":["subnet-0123456789abcdef0","subnet-0123456789abcdef1"],"securityGroups":["sg-0123456789abcdef0"]}' \
  --efs-access-points '[{"accessPointArn":"arn:aws:elasticfilesystem:us-west-2:123456789012:access-point/fsap-0123456789abcdef0","mountPath":"/mnt/efs"}]'

agentcore deploy
```

---    

- `S3 Files access point`:
  - **Attach an S3 Files access point** ARN at a mount path under `/mnt`. 
  - Files at the mount path sync `bidirectionally` with the backing S3 bucket.
  - It requires a VPC.

```sh
agentcore add harness \
  --name data_agent \
  --network-mode VPC \
  --network-config '{"subnets":["subnet-0123456789abcdef0","subnet-0123456789abcdef1"],"securityGroups":["sg-0123456789abcdef0"]}' \
  --s3-access-points '[{"accessPointArn":"arn:aws:s3files:us-west-2:123456789012:file-system/fs-0123456789abcdef0/access-point/fsap-0123456789abcdef0","mountPath":"/mnt/s3data"}]'

agentcore deploy
```