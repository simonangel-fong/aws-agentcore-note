# AgentCore - harness

[back](../../README.md)

- [AgentCore - harness](#agentcore---harness)
  - [AgentCore harness](#agentcore-harness)

---

## AgentCore harness

- `harness`
  - an **orchestration layer** that calls the model, picks tools, passes results back, manages context, and handles failures.
- Running it in production takes real infrastructure underneath: compute, a sandbox, secure tool connections, filesystem, memory, identity, and observability. Together, they form the agent harness, the system that lets an agent actually run.

Standing one up locally is fast. Production is where the work explodes, and the moment it has to serve more than one user, a whole new layer shows up: concurrency, isolation, identity, state, scaling. Until now, every team did that work themselves.

The managed agent harness in AgentCore turns that work into configuration. You declare what your agent does (model, tools, skills, instructions); AgentCore handles the environment, compute, memory, identity, networking, and observability that turn the config into a running agent. Trying a different model or adding a new tool is a config change, not a code rewrite.