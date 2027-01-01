# AgentCore Runtime - Privilege mode (Instance)

[back](../../README.md)

- [AgentCore Runtime - Privilege mode (Instance)](#agentcore-runtime---privilege-mode-instance)
  - [Privilege Mode](#privilege-mode)

---

## Privilege Mode

- `privilege mode`
  - controls whether agents on the `Instances` compute type run with **elevated privileges** on their instance. 
  - Run agents with elevated privileges when their tools **need full access** to the operating system. 

- `linux.privilegeMode`:
  - `STANDARD`
    - default
    - agent runs **without elevated privileges**. 
      - On Linux, the agent doesn’t run as root and has no Linux capabilities. 
      - A `code agent` runs as a dedicated, **unprivileged user**. 
      - A `container agent` runs in a **user namespace**. Root inside the container maps to an unprivileged user on the instance.
  - `PRIVILEGED`
    - agent runs with **elevated privileges** on its instance. 
      - On Linux, the agent runs **as root**. 
      - A `code agent` runs as **user ID 0**. 
      - A `container agent` runs with the same privileges as a container started with `docker run --privileged`.

- A `session` that runs a **privileged agent** runs **only** that agent.