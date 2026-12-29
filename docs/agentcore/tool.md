# AgentCore - Tool

[back](../../README.md)

- [AgentCore - Tool](#agentcore---tool)
  - [Tool](#tool)
  - [Code Interpreter](#code-interpreter)
  - [Browser tool](#browser-tool)
    - [Browser live view \& replay](#browser-live-view--replay)
    - [Handling captchas](#handling-captchas)
  - [Network Modes](#network-modes)

---

## Tool

- `AgentCore tools`
  - modular capabilities that give AI agents **actions** they can take, such as running code, using a browser, searching the web, and calling external APIs.

- **Built-in Tools**
  - `Code Interpreter`:
    - **Runs code in an isolated sandbox** for data analysis, calculations, and scripts.
    - Execute Python, TypeScript, JavaScript
    - Secure sandbox environment
    - Data analysis & processing

  - `Browser`:
    - Gives agents a managed **cloud browser** to click buttons, fill forms, and navigate web apps.
    - Cloud-based browser automation
    - Interact with websites as humans do
    - Secure, isolated sessions
  - `Web Search`:
    - Lets agents **search the web** for current information.

---

## Code Interpreter

- Isolated Sandbox per session security
- Session Timeout automatic cleanup
- File Operations upload/download/process
- VPC Support private network access

---

- API operations
  - `executeCode`: Run Python/JS/TS code
  - `executeCommand`: Run shell commands
  - `writeFiles`: Add files to session
  - `readFiles`: Retrieve processed files
  - `removeFiles`: Clean up files
  - `listFiles`: See session files

---

## Browser tool

- Visual understanding (how humans see pages)
- Form interaction (click, type, submit)
- Secure isolation from local machine
- No browser management overhead
- JavaScript execution (dynamic content)
- Serverless infrastructure (autoscale)

---

### Browser live view & replay

- **Live interactive view**
  - See what the browser sees in real-time
  - Human can take control if needed
  - Handle CAPTCHAs manually
  - Debug agent behavior live

- **Session replay**
  - Record all browser interactions
  - Review agent actions after completion
  - Audit trail for compliance
  - Debugging failed automations

---

### Handling captchas

- **Anti-pattern**
  - Use Browser for general web searches
  - Try to solve CAPTCHAs programmatically

- **Best practice**
  - Use non-browser tools for search (Tavily, Perplexity)
  - Use Browser only for specific page actions
  - Implement Live View for human intervention
  - Let users solve CAPTCHAs when needed

---

## Network Modes

- `VPC mode`:
  - for internal
  - Databases, internal APIs
- `Public mode`:
  - for public access
  - Public APIs, web scraping

---
