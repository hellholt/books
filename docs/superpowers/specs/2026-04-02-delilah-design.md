# Delilah — Personal Library Manager and Reading Advisor

## Overview

Delilah is a Rust CLI tool and MCP server that manages a personal book library as a directed graph. It combines structured metadata with LLM-powered enrichment to act as a personal librarian — recommending reading order, explaining why a book matters to the reader personally, and mapping connections between books.

The project lives in `ndouglas/delilah`. Book data lives in `hellholt/books` as YAML files.

## Core Principles

- **YAML is the source of truth.** One YAML file per book, human-readable, git-diffable.
- **SurrealDB is a derived cache.** Always rebuildable from YAML. Provides fast graph traversal and full-text search.
- **LLM is central, not bolted on.** Every book gets personalized context: why *this reader* should care, what they'll get out of it, and what it connects to.
- **Dual interface.** Standalone CLI for direct use; MCP server for conversational use within Claude Code sessions.

## Data Model

### Book YAML File

One file per book, stored in the data directory (configurable, defaults to `hellholt/books/data/`). Filename stem is the book ID used for graph references.

```yaml
title: "Structure and Interpretation of Computer Programs"
author: "Harold Abelson, Gerald Jay Sussman"
isbn: "9780262510875"
pages: 657
pub_year: 1996
genre: "Computer Science"
tags:
  - programming
  - fundamentals
  - functional-programming
  - scheme

enrichment:
  summary: "A foundational text on computational thinking..."
  why_read: "Bridges your interest in systems thinking with programming at a fundamental level."
  expected_value: "Deep understanding of building complex systems from simple parts."
  difficulty: "challenging"
  estimated_hours: 80

connections:
  - target: "crafting-interpreters"
    relationship: "leads_into"
    reason: "SICP gives you the theoretical foundation; Crafting Interpreters gives you the practical implementation"
  - target: "design-patterns"
    relationship: "complements"
    reason: "Different vocabulary for the same underlying ideas about abstraction"

notes: []

added: 2026-04-02
category: system_design
```

#### Fields

| Field | Type | Required | Description |
|---|---|---|---|
| `title` | string | yes | Full book title |
| `author` | string | yes | Author(s), comma-separated for multiple |
| `isbn` | string | no | ISBN-13 preferred |
| `pages` | integer | no | Page count |
| `pub_year` | integer | no | Publication year |
| `genre` | string | no | Primary genre |
| `tags` | list of strings | no | Freeform tags for cross-cutting concerns |
| `enrichment.summary` | string | no | LLM-generated or manual book summary |
| `enrichment.why_read` | string | no | Personalized reason to read this book |
| `enrichment.expected_value` | string | no | What the reader will gain |
| `enrichment.difficulty` | string | no | One of: introductory, moderate, challenging, advanced |
| `enrichment.estimated_hours` | integer | no | Rough estimate to complete |
| `connections` | list | no | Graph edges to other books |
| `connections[].target` | string | yes | Book ID (filename stem) of the target |
| `connections[].relationship` | string | yes | One of: leads_into, complements, prerequisite, alternative, deepens |
| `connections[].reason` | string | yes | Why this connection exists |
| `notes` | list of objects | no | Personal annotations. Each note has `text` (string) and `date` (date) fields |
| `added` | date | yes | Date added to library |
| `category` | string | yes | Maps to the category files in hellholt/books |

### Relationship Types

| Type | Meaning |
|---|---|
| `leads_into` | Read A before B; A sets up concepts B builds on |
| `prerequisite` | B assumes knowledge from A; stronger than leads_into |
| `complements` | A and B cover similar ground from different angles |
| `alternative` | A and B cover the same material; pick one |
| `deepens` | B goes deeper on a topic A introduces |

### Profile File

Lives in the data directory as `profile.yaml`.

```yaml
name: "Nathan"
background: |
  Senior software engineer with deep interests in systems thinking,
  game design, complexity science, and AI/ML. Reads in short bursts
  rather than long sessions. Ravenous but commitment-averse.
goals:
  - "Build expertise in ML/AI systems and theory"
  - "Deepen game design and procedural generation knowledge"
  - "Prepare for potential relocation to France within ~2 years"
reading_style:
  preference: "practical over theoretical when possible"
  session_length: "short bursts"
  strength: "breadth, pattern recognition across domains"
  weakness: "finishing individual books"

observations: []
```

The `observations` list is appended to by the LLM over time as it notices patterns in the reader's annotations, ratings, and reading behavior.

## Architecture

### Crate Structure

Single Rust binary crate with the following modules:

| Module | Responsibility |
|---|---|
| `cli` | Command parsing and dispatch via clap |
| `store` | YAML file read/write — the canonical data layer |
| `cache` | SurrealDB embedded — rebuild from YAML, graph queries, full-text search |
| `enrichment` | LLM integration — prompt construction, structured response parsing, Claude API calls (CLI mode only) |
| `import` | Bulk import from hellholt/books markdown files, Goodreads CSV |
| `export` | Blog markdown generation, BlueSky post formatting, reading reports |
| `graph` | Reading path computation — "what next?" queries combining SurrealDB traversal with LLM reasoning |
| `mcp` | MCP server implementation — stdio transport, exposes core functionality as MCP tools |

### Data Flow

```
YAML files (source of truth)
    ↕ store module reads/writes
delilah binary
    → cache module rebuilds SurrealDB on changes
    → enrichment module calls Claude API (CLI mode)
    → graph module queries SurrealDB for paths/connections
    → export module generates blog/social content
    → mcp module exposes read/write tools for Claude Code
```

### LLM Integration — Two Modes

**CLI mode:** Delilah calls the Claude API directly. The enrichment module builds a prompt containing the book data, user profile, and relevant graph neighborhood, then parses the structured response back into YAML fields.

**MCP mode:** Delilah does not make LLM calls. Instead, MCP tools return the book data, profile, and graph context as structured output. The calling Claude Code session performs the reasoning and writes enrichments back via MCP write tools (e.g., `delilah_update_enrichment`, `delilah_add_connection`). This avoids nested LLM calls and keeps costs down.

### SurrealDB Cache

The SurrealDB embedded database stores:

- **`book` records** mirroring YAML fields for fast queries
- **`connects_to` graph edges** between books with relationship type and reason
- **Full-text index** across title, author, summary, tags, notes

The cache is always rebuildable: `delilah rebuild` drops and recreates from YAML. Incremental updates happen on add/enrich/connect operations.

The `.db` file is gitignored — it is a derived artifact.

## CLI Interface

```
# Adding books
delilah add "Structure and Interpretation of Computer Programs"
delilah add "SICP" --author "Abelson, Sussman"
delilah add --batch books.system_design.md

# Browsing and searching
delilah list
delilah list --category system_design
delilah list --tag functional-programming
delilah show sicp
delilah search "concurrency"

# Enrichment (CLI mode — calls Claude API)
delilah enrich sicp
delilah enrich --category ml_ai
delilah enrich --all

# Graph and connections
delilah connect sicp crafting-interpreters --relationship leads_into
delilah path sicp                     # what to read after SICP
delilah plan --category game_design   # reading order for a category
delilah plan --next 5                 # best 5 books to read right now
delilah graph                         # DOT output of the full graph

# Annotations
delilah note sicp "Chapter 1 metalinguistic abstraction blew my mind"
delilah note sicp --ask "What should I pay attention to in chapter 3?"

# Profile
delilah profile
delilah profile edit                  # opens $EDITOR

# Export
delilah export sicp --blog
delilah export sicp --bluesky
delilah report

# Maintenance
delilah rebuild
delilah import goodreads.csv

# MCP server
delilah serve                         # start MCP server (stdio transport)
```

## MCP Server

Started via `delilah serve` using stdio transport. Configured in Claude Code settings:

```json
{
  "mcpServers": {
    "delilah": {
      "command": "delilah",
      "args": ["serve"]
    }
  }
}
```

### MCP Tools

**Read tools** — return structured data for Claude to reason about:

| Tool | Description |
|---|---|
| `delilah_list` | List books with optional category/tag filters |
| `delilah_show` | Full detail for a book including enrichment and connections |
| `delilah_search` | Full-text search across all fields |
| `delilah_graph_neighbors` | Get a book's connections and their connections |
| `delilah_path` | Get suggested reading paths from a book |
| `delilah_profile` | Return the user profile for context |
| `delilah_report` | Library statistics |

**Write tools** — allow Claude to push enrichments and updates:

| Tool | Description |
|---|---|
| `delilah_add` | Add a new book |
| `delilah_update_enrichment` | Update a book's enrichment fields |
| `delilah_add_connection` | Add a graph edge between two books |
| `delilah_remove_connection` | Remove a graph edge |
| `delilah_add_note` | Add a note to a book |
| `delilah_add_observation` | Append an observation to the user profile |
| `delilah_rebuild` | Rebuild the SurrealDB cache |

In MCP mode, the calling Claude session receives the raw data and graph context, performs the LLM reasoning itself, and writes results back through the write tools.

## Import

### From hellholt/books Markdown Files

The existing `books.<category>.md` files use this format:

```markdown
# Category Name
- *Book Title*
- *Book Title*, by Author Name
```

`delilah add --batch books.system_design.md` parses these and creates one YAML file per book, setting the category from the filename. When an author is present in the markdown, it's captured. When absent, the enrichment step fills it in.

### From Goodreads CSV

Standard Goodreads export format. Maps Title, Author, ISBN, Number of Pages, Year Published, and My Rating to the corresponding YAML fields.

## Export

### Blog (Markdown)

Generates a markdown file suitable for Hugo (the existing hellholt/blog stack) with frontmatter and a post body drawing from the book's enrichment, notes, and connections.

### BlueSky

Formats a short post (300 character limit) summarizing a reading note or book recommendation. Includes the book title, a key takeaway, and relevant tags.

### Reports

Reading statistics: books by category, enrichment coverage, graph connectivity, suggested next reads.

## Configuration

Delilah looks for configuration in this priority order:

1. CLI flags
2. Environment variables (`DELILAH_DATA_DIR`, `DELILAH_DB_PATH`, `ANTHROPIC_API_KEY`)
3. Config file (`~/.config/delilah/config.toml`)
4. Defaults

```toml
[paths]
data_dir = "~/Projects/hellholt/books/data"
db_path = "~/.local/share/delilah/delilah.db"

[llm]
model = "claude-sonnet-4-6"
max_tokens = 4096

[export]
blog_dir = "~/Projects/hellholt/blog/content/books"
```

## Key Dependencies

| Crate | Purpose |
|---|---|
| `clap` | CLI argument parsing |
| `serde` + `serde_yaml` | YAML serialization |
| `surrealdb` | Embedded document/graph database |
| `anthropic` (or `reqwest` + manual API) | Claude API client for CLI-mode enrichment |
| `rmcp` or similar | MCP server implementation |
| `tokio` | Async runtime (required by SurrealDB and MCP) |
| `chrono` | Date handling |
