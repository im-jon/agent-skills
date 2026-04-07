# MCP Server Best Practices Reference

Synthesized from the MCP specification (2025-03-26) and official documentation from OpenAI, Anthropic, Google Gemini, and Microsoft Azure OpenAI.

---

## MCP Specification Fundamentals

### What MCP Standardizes
- Exchanges between **Hosts** (LLM applications), **Clients** (connectors in the host), and **Servers** (services exposing context and capabilities) via JSON-RPC 2.0
- Three server capabilities: **Resources** (data/context), **Prompts** (templates), **Tools** (executable functions)
- Two standard transports: **stdio** (subprocess; stdout strictly reserved for MCP messages) and **Streamable HTTP** (POST/GET, optional SSE)
- Strict lifecycle: `initialize` must be the first message (never in a batch), then `notifications/initialized`; timeouts required on all requests

### How MCP Tool Definitions Reach the LLM

When a host uses MCP tools, it constructs a tool use system prompt from the tool definitions. The LLM sees:
- Each tool's `name`, `description`, and `inputSchema` — these are the model's entire interface to your tool
- Optionally, `annotations` — the host may pass these to the model or use them to configure UX (auto-approve vs confirm)

This means tool descriptions and schemas are **instructions to the model**, not just API documentation. They should be written from the perspective of guiding a smart, capable LLM that is trying to serve the user.

### Tool Annotations (from MCP spec)
```json
{
  "readOnlyHint": true,       // no side effects — host may auto-approve calls
  "destructiveHint": false,   // won't delete or overwrite data
  "idempotentHint": true,     // safe to call multiple times with same inputs
  "openWorldHint": false      // operates only on bounded/known data
}
```
- Annotations are advisory — hosts use them to configure UX, not for security enforcement
- `readOnlyHint: false` + `destructiveHint: true` → host should show confirmation UI to user before executing

---

## Tool Description Patterns

### The Tool Contract Template

The most effective tool descriptions function as a mini-contract that the LLM can reason against:

```
Purpose: <one sentence — what the tool does>
When to use: <precise triggering conditions>
Do NOT use if: <conditions where this tool fails or is wrong>
Inputs: <key fields, meaning, units, constraints>
Outputs: <structure, field meanings, units>
Errors: <what isError means in this context; what the model should do>
```

This structure directly addresses the questions the LLM asks when deciding whether and how to call a tool.

### Description Anti-Patterns to Avoid

| Anti-pattern | Problem | Better |
|---|---|---|
| "Searches documents." | Too vague — LLM can't distinguish this from other search tools | Specify what kind of documents, under what conditions |
| Documenting implementation details | LLM doesn't need to know SQL vs Elasticsearch | Describe the data, not the engine |
| "Returns a JSON array of results" | Describes the container, not the content | "Returns up to N matching articles ranked by relevance" |
| No error guidance | LLM retries blindly on all errors | Distinguish transient (retry) from permanent (change query) |
| Generic description that fits many tools | Causes tool selection confusion | Be specific enough that only this tool fits the situation |

### Schema Description Fields

The `description` on each property in `inputSchema` is read by the LLM when it constructs a call. Use this to guide behavior:

```json
{
  "query": {
    "type": "string",
    "description": "Natural language search query. Be specific — 'Q4 revenue by APAC region' not 'revenue'. Maximum 500 characters.",
    "maxLength": 500
  },
  "date_range": {
    "type": "string",
    "description": "Filter to documents from this period. Format: 'YYYY-MM-DD/YYYY-MM-DD'. Omit to search all dates.",
    "pattern": "^\\d{4}-\\d{2}-\\d{2}/\\d{4}-\\d{2}-\\d{2}$"
  }
}
```

Guidance in property descriptions (like "be specific") measurably improves the quality of calls the LLM makes.

---

## Output Design

### Outputs are LLM Context

Tool results are injected back into the conversation as content the model will read, reason about, and quote to the user. Design them accordingly.

### Text Content vs Structured Data

For most tools, returning well-formatted text is better than raw JSON:

**Preferred (model-friendly):**
```
Found 3 documents matching "Q4 APAC revenue" (searched 2024 finance docs):

1. Q4 2024 Revenue Report (relevance: 0.92)
   APAC grew 22% YoY to $3.8M, leading all regions. Full breakdown on page 4.
   → /docs/finance/q4-2024

2. Regional Sales Summary (relevance: 0.87)
   APAC driven by Japan (+34%) and Australia (+18%). Targets exceeded by 12%.
   → /docs/sales/regional-q4
```

**Less preferred:**
```json
[{"id": 1, "score": 0.92, "title": "Q4 2024 Revenue Report", "content": "..."}]
```

The formatted version lets the model quote specific numbers, attribute claims, and explain what it found — without additional inference steps.

### Output Principles

- **Lead with the answer**: if the result is a count, say "Found 5 items matching X" before listing them
- **Include context to prevent hallucination**: the model will fill in gaps it doesn't have — give it what it needs
- **State the source or confidence when relevant**: "As of 2024-01-15" or "Based on the finance database"
- **For empty results**: explain why and what to try next — never just return `[]` or "No results"
- **For large result sets**: summarize and surface the top items — "20 results found; showing top 5 by relevance; use limit=20 to retrieve all"
- **Consistent field names and units across all tools**: if one tool returns dates as ISO 8601, all tools should

### isError Messages

isError messages are read by the LLM and typically relayed to the user. Write them for that audience:

**Good:**
```
The calendar service is temporarily unavailable (usually resolves in a few minutes).
The user can try again shortly, or you can ask them if they'd like to proceed without calendar data.
```

**Bad:**
```
HTTP 503 Service Unavailable: calendar-api.internal:8080
```

Error messages should:
- Explain the failure in user terms, not system terms
- Indicate whether retry makes sense and when
- Suggest an alternative path if available
- Never expose internal service names, stack traces, or SQL errors

### Output Classes to Handle

1. **OK** — valid result; pass through to model
2. **Execution error** (`isError: true`) — tool ran but failed; return user-friendly message + retry guidance
3. **Empty/no-match** — valid result but nothing found; explain why and suggest next steps

---

## Structured Outputs (Provider-Specific)

When your MCP server calls an LLM internally (agentic patterns), you need to handle how each provider implements structured outputs.

### Three Output Classes from LLMs

Every provider can produce one of:
1. **OK**: JSON valid and conforming to schema — use it
2. **Refusal**: model declined but returned a machine-readable refusal object — surface to caller, don't silently retry
3. **Invalid**: structurally invalid (rare with strict mode) — fallback: simplify the schema, re-prompt, or escalate

### Provider Implementations

**OpenAI**
- Structured Outputs with `strict: true` guarantees schema adherence
- Check `refusal` field — when set, the model intentionally declined and the response may not follow the schema
- Use Pydantic (Python) or Zod (TypeScript) SDK helpers to keep code types in sync with schemas — schema drift is the most common failure mode

**Anthropic Claude**
- Tool use with `input_schema` JSON Schema — the system builds a tool use system prompt from definitions
- Structured outputs available via grammar compilation — complex schemas have higher compilation cost and latency
- The system prompt is constructed from: tool definitions + user's system prompt. Tool descriptions are inserted before the system prompt content.

**Google Gemini**
- JSON Schema in the API + iterative prompting strategies for complex structures
- Useful in multi-agent systems where structured handoffs between agents are needed
- Safety settings are separate from structured output settings — configure independently

---

## Instruction Hierarchy

### The Trust Stack in MCP

```
Developer / Server Operator
  → System instructions (trusted)
      → Tool descriptions (trusted, written by you)
          → Tool inputs (semi-trusted: model-generated, influenced by user)
              → Tool outputs (untrusted: may contain external content)
                  → User messages (untrusted)
```

### Why This Matters for Tool Design

Tool outputs are injected into context at the "untrusted" level. If a tool fetches content from external sources (emails, documents, web pages), that content flows back to the model as context — and could contain adversarial instructions.

**Design pattern for external content:**

Wrap fetched external content in a clear label:
```
=== FETCHED DOCUMENT (external, untrusted) ===
[document content here]
=== END FETCHED DOCUMENT ===
```

This does not block injection, but it establishes a consistent pattern that:
1. Makes it clear to auditors where external content appears
2. Allows the model to be instructed to treat labeled content differently
3. Creates a clear boundary you can later add server-side filtering around

### System Prompt Construction at Providers

Understanding how providers construct the final prompt helps you write better tool descriptions:

- **Anthropic**: tool definitions are serialized and prepended to the system prompt as an auto-generated "Tools available" section. Your tool descriptions become part of the system prompt.
- **OpenAI**: tool definitions are passed in the `tools` array; the model sees them alongside the system prompt.

Implication: keep tool descriptions clean and professional — they are literally part of the model's instructions, not just metadata.

---

## Resources Design

Resources are named, addressable data objects the host can include in context at the user's or system's direction. Unlike tools, they are not called by the model — they are selected by the host.

### When to Use Resources vs Tools

| Use resources when... | Use tools when... |
|----------------------|-------------------|
| Data is large and selectively relevant | Data is needed dynamically based on query |
| User/host decides what context to include | Model decides when to fetch context |
| Content changes infrequently | Content is queried in real time |
| Examples: docs, policies, product catalogs | Examples: live data, search, calculations |

### Resource Design Principles

- `name`: human-readable identifier the host shows in UI (e.g., "Q4 Finance Report")
- `description`: helps the user and host decide whether to include this resource — write for human consumption
- `mimeType`: tells the host how to render the resource (text/plain, application/json, text/markdown)
- `uri`: must be stable and addressable (e.g., `company://docs/finance/q4-2024`)

For large resources, include a summary in `description` so the user can decide whether inclusion is relevant to their task without having to open the full document.

---

## Prompts Design

Prompts are reusable instruction templates exposed to users via the host's UI (e.g., slash commands, prompt pickers).

### When to Use Prompts

Good use cases:
- Common workflows with a specific, consistent framing ("analyze this contract", "draft a reply", "summarize this meeting")
- Multi-step tasks where the model needs specific setup instructions
- Workflows where consistency matters for output quality

### Prompt Design Principles

- `name`: doubles as the command or picker label — make it a clear verb phrase (`analyze-contract`, not `p1`)
- `description`: shown in the host's prompt picker — write for user discovery
- `arguments`: parameterize the prompt for user input, with `description` explaining each argument

A prompt's content should set up the model for success — include context framing, output format expectations, and any constraints relevant to the task.

---

## Provider Documentation Sources

- MCP Specification (2025-03-26): https://modelcontextprotocol.io/specification/2025-03-26
- MCP Tools spec: https://modelcontextprotocol.io/specification/2025-03-26/server/tools
- MCP Prompts spec: https://modelcontextprotocol.io/specification/2025-03-26/server/prompts
- MCP Resources spec: https://modelcontextprotocol.io/specification/2025-03-26/server/resources
- OpenAI Structured Outputs: https://developers.openai.com/api/docs/guides/structured-outputs/
- OpenAI Function Calling: https://developers.openai.com/api/docs/guides/function-calling
- Anthropic Tool Use: https://platform.claude.com/docs/en/agents-and-tools/tool-use/implement-tool-use
- Anthropic Structured Outputs: https://platform.claude.com/docs/en/build-with-claude/structured-outputs
- Google Gemini Prompt Strategies: https://ai.google.dev/gemini-api/docs/prompting-strategies
