# AgentCore - Harness Skills

[Back](../../README.md)

- [AgentCore - Harness Skills](#agentcore---harness-skills)
  - [Skills](#skills)
    - [AWS skills](#aws-skills)
    - [Git (HTTPS) skills](#git-https-skills)
    - [Amazon S3 skills](#amazon-s3-skills)
    - [Filesystem path skills](#filesystem-path-skills)
  - [Lab: Skill](#lab-skill)
    - [AgentCore CLI](#agentcore-cli)
    - [Terraform](#terraform)

---

## Skills

- `Agent Skills`
  - bundles of markdown and scripts that **give the agent domain knowledge on demand**.
  - Each skill follows the open `AgentSkills.io` standard: a SKILL.md file with YAML frontmatter (name, description) and markdown instructions, plus optional scripts/, references/, and assets/ directories.

- use `progressive disclosure`:
  - **metadata is injected** into the `system prompt` upfront (~100 tokens)
  - **full instructions** are loaded on demand via a tool call.
    - avoids flooding the context window with instructions the agent may not need.

- supports four skill sources:
  - **AWS Skills**:
  - **Git (HTTPS)**:
  - **Amazon S3**:
  - **Path (filesystem)**:

---

- Skills are **fetched once per session** on the **first invocation**.
  - Within a session, skills **persist on disk** across multiple invocations.
  - When the **VM expires** and a **new session** starts, skills are **re-fetched** to guarantee freshness.

---

### AWS skills

- `AWS skills`:
  - **pre-built skills** that enable your agents to **interact with AWS services**.
  - They are organized hierarchically and selected via glob patterns.

- Category
  - Core skills
  - Analytics skills
  - Operations skills
  - Storage skills

- Example

```sh
# Enable all AWS skills
agentcore add harness   \
  --name my_harness     \
  --skills '[{"awsSkills":{}}]'

# Enable skills by category
agentcore add harness \
  --name my_harness \
  --skills '[{"awsSkills":{"paths":["core-skills/*","specialized-skills/operations-skills/*"]}}]'

# Enable a single specific skill
agentcore add harness \
  --name my_harness \
  --skills '[{"awsSkills":{"paths":["core-skills/aws-cdk"]}}]'

# apply
agentcore deploy
```

---

### Git (HTTPS) skills

- Clone a skill from any public or private Git repository.

- Example

```sh
agentcore add harness   \
  --name my_harness     \
  --skills '[{"gitUrl":"https://github.com/anthropics/skills","path":"skills/docx"}]'

agentcore deploy
```

---

### Amazon S3 skills

- Fetch a skill from a customer-owned S3 bucket. Uses the harness execution role credentials.
- The execution role must have `s3:GetObject` and `s3:ListBucket` permissions on the bucket.

- Example

```sh
agentcore add harness \
  --name my_harness \
  --skills '[{"s3Uri":"s3://my-skills-bucket/skills/company-style/"}]'

agentcore deploy
```

---

### Filesystem path skills

- Reference a skill already on the harness filesystem - **baked into the container image** or **installed at session start** via `InvokeAgentRuntimeCommand`.

```sh
agentcore add harness \
  --name my_harness \
  --skills '[{"path":".agents/skills/xlsx"}]'

agentcore deploy
```

---

## Lab: Skill

### AgentCore CLI

- AWS skills

```sh
cd agentcore-cli

# create project
agentcore create --name HarnessSkillProject
cd HarnessSkillProject

# add harness with one AWS skill
agentcore add harness \
  --name CdkHelper \
  --system-prompt "You are an AWS assistant. Use your skills when they match the request." \
  --skills '[{"awsSkills":{"paths":["core-skills/aws-cdk"]}}]'

# deploy
agentcore deploy --region us-east-1
```

- The skill is saved in `app/CdkHelper/harness.yaml`. To change skills later, edit this list and run `agentcore deploy` again.

```yaml
skills:
  - awsSkills:
      paths:
        - core-skills/aws-cdk
```

- Test the skill
  - First, check that the agent can see the skill:

```sh
SESSION_ID="$(uuidgen)"

agentcore invoke --harness CdkHelper  \
  --session-id "$SESSION_ID"  \
  --prompt "Which skills do you have? List their names and descriptions."

  # "transcript": [
  #   {
  #     "kind": "user",
  #     "text": "Which skills do you have? List their names and descriptions."
  #   },
  #   {
  #     "kind": "text",
  #     "text": "I have one skill available:\n\n**aws-cdk**\n- **Description:** Authors, deploys, and troubleshoots AWS infrastructure using CDK with TypeScript or Python. It covers best practices, stack architecture, and construct patterns.\n- **When it applies:**\n  - Writing CDK constructs\n  - Bootstrapping environments\n  - Running `cdk deploy`, `cdk synth`, or `cdk diff`\n  - Fixing CDK or CloudFormation errors\n  - Planning stack structure\n  - Importing existing resources\n  - Resolving drift\n  - Refactoring stacks without resource replacement\n\nI can also use general tools: running shell commands, reading, writing and editing files, fetching web pages, delegating to subagents, and tracking task lists.",
  #     "streaming": false
  #   }
  # ]

```

- Then, ask for something that needs it. `transcript` should show the agent loading the skill:

```sh
agentcore invoke --harness CdkHelper  \
  --session-id "$SESSION_ID"  \
  --prompt "Create a CDK stack in TypeScript for a Lambda function with an S3 trigger. Show the code only, do not deploy."
```

- Clean up

```sh
agentcore remove all --yes
agentcore deploy --yes
```

---

### Terraform

- S3 skills
  - Write a custom skill, upload it to S3, and attach it to a harness.

- `skills/company-style/SKILL.md`: the skill
  - The agent always sees `name` and `description`. It loads the rest only when the request matches.

- Deploy

```sh
cd terraform/harness_skill

terraform init
terraform validate
terraform plan
# Plan: 5 to add, 0 to change, 0 to destroy.

terraform apply
```

- Test the skill

```sh
agentcore invoke \
  --region "$(terraform output -raw region)" \
  --harness "$(terraform output -raw harness_arn)" \
  --session-id "$(uuidgen)" \
  --prompt "Write a release note: the login page now supports passkeys. Users can add one in Settings."

  # "transcript": [
  #   {
  #     "kind": "user",
  #     "text": "Write a release note: the login page now supports passkeys. Users can add one in Settings."
  #   },
  #   {
  #     "kind": "tool",
  #     "toolUseId": "tooluse_Q4kUApaWmv3cuhsMsS6xKL",
  #     "name": "skills",
  #     "input": "{\"skill_name\":\"company-style\"}",
  #     "status": "success",
  #     "result": "# Company style\n\nFollow these rules in every announcement, release note and summary:\n\n1. Start with a line in this format: `[ACME] <title>`\n2. Write a one-sentence summary.\n3. Add a \"What changed\" list with three bullets at most.\n4. Add a \"What you need to do\" section. Write \"Nothing\" if no action is needed.\n5. End with: `Questions? Contact the ACME platform team.`\n\nUse plain words and short sentences. Do not use exclamation marks.\n\n---\nLocation: /home/.agents/skills/s3/company-style/SKILL.md"
  #   },
  #   {
  #     "kind": "text",
  #     "text": "[ACME] Passkey support on the login page\n\nYou can now sign in with a passkey on the login page.\n\n**What changed**\n- The login page now supports passkeys.\n- You can add a passkey in Settings.\n\n**What you need to do**\nNothing. If you want to use a passkey, add one in Settings.\n\nQuestions? Contact the ACME platform team.",
  #     "streaming": false
  #   }
  # ]

```

- To change the skill, edit `SKILL.md`, run `terraform apply`, and use a **new session ID**. Skills are fetched once per session.

- Clean up

```sh
# remove log group
aws logs delete-log-group \
  --region "$(terraform output -raw region)" \
  --log-group-name "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT"

terraform destroy
```

---
