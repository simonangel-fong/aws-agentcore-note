# AgentCore Runtime - File system

[back](../../README.md)

- [AgentCore Runtime - File system](#agentcore-runtime---file-system)
  - [File system](#file-system)

---

## File system

- supports **persistent file systems** through the `filesystemConfigurations` parameter. 
- supports two categories of file system configurations:
  - `Managed storage`
    - Service-managed storage where AgentCore handles all storage operations. 
    - two managed types:
      - `Session storage` (Preview):
        - Per-session storage on microVM runtimes that **persists across stop/resume cycles**. 
        - Isolated per session. 
      - `Capacity provider volumes`:
        - `Amazon EBS` volumes on `Instances runtimes`, defined on the capacity provider and mounted by logical name.
        - Persist across session stop/resume.
  - `Bring-your-own file system`
    - Attach your own `Amazon S3 Files (S3 Files)` or `Amazon Elastic File System (Amazon EFS)` access points, or mount your own `Amazon S3 bucket`, directly to your agent runtime. 
    - Amazon S3 Files and Amazon EFS access points support VPC mode, or PUBLIC mode on platform version V2. Shared across sessions and agents, or scoped to each session with an S3 bucket prefix. Available on microVM runtimes.

 - On `microVM` runtimes, you can **combine** `session storage` with `bring-your-own file systems` on a single agent runtime (up to 5 total configurations).

- example

```sh
agentcore add runtime --name myagent --language python --platform-version V2 \
  --role-arn "arn:aws:iam::<account-id>:role/AgentExecutionRole" \
  --filesystem-configurations '[{"s3BucketMount":{"bucket":"amzn-s3-demo-bucket","mountPath":"/mnt/data","prefix":"sessions/{runtimeSessionId}/"}}]'

agentcore deploy
```