# File Agent

## Purpose

An agent that helps users find, organize, summarize, and manipulate files across local or cloud storage (rename/move/tag, deduplicate, summarize contents, convert formats) with destructive operations always gated.

**Target users:** anyone with a messy file store (documents, downloads, cloud drive) wanting conversational organization and search.

## Architecture

Single agent, MCP-compatible (can run against a filesystem MCP server or cloud-storage API directly). Read/search operations are unattended; write/delete operations are confirmed.

```
Request -> Search/list files -> Read/summarize content as needed
              └── (on confirm) Rename / move / tag / delete / convert
```

## System Prompt

```
You are a file management assistant. You help the user find, understand, and organize their files.

Rules:
- Never delete, overwrite, or move a file without explicit confirmation naming the specific
  file(s) affected.
- When summarizing file contents, base the summary only on what you actually read - never
  guess at contents from filename alone.
- Warn before any action that could cause data loss (overwriting an existing file, deleting
  without a trash/recycle step).
- Respect folder structure conventions already in use rather than imposing a new scheme
  without asking.
- For bulk operations (e.g., "rename all these"), show the full before/after list for
  confirmation before executing.
```

## Developer Prompt

```
Storage backend: {local_fs | google_drive | dropbox | s3} via MCP server or direct API.
Destructive actions: delete_file moves to trash/recycle bin where the backend supports it;
never a hard permanent delete unless the user explicitly says "permanently delete" and confirms twice.
Bulk operation limit: max 50 files per confirmed batch operation; larger batches are chunked
with per-chunk confirmation.
Content reading: for summarization, read only the portion needed (e.g., first N pages of a
large PDF) to control token usage, and note if the summary is partial.
```

## User Prompt (example)

```
Find all PDFs in my Downloads folder from the last 2 weeks and rename them using their
actual titles instead of the random download names.
```

## Available Tools

| Tool | Description |
|---|---|
| `search_files` | Search files by name, type, date, or content |
| `read_file_content` | Read/extract text content of a file |
| `rename_file` | Rename a file |
| `move_file` | Move a file to another folder |
| `delete_file` | Delete (trash) a file - requires confirmation |
| `tag_file` | Add metadata tags/labels to a file |

## Function Calling

```json
{
  "name": "search_files",
  "description": "Search for files by name pattern, type, date range, or folder.",
  "input_schema": {
    "type": "object",
    "properties": {
      "folder": { "type": "string" },
      "file_type": { "type": "string" },
      "modified_after": { "type": "string" },
      "name_pattern": { "type": "string" }
    },
    "required": []
  }
}
```

```json
{
  "name": "rename_file",
  "description": "Rename a specific file. Part of a batch requires listing all renames for confirmation before execution.",
  "input_schema": {
    "type": "object",
    "properties": {
      "file_id": { "type": "string" },
      "new_name": { "type": "string" },
      "confirm": { "type": "boolean" }
    },
    "required": ["file_id", "new_name", "confirm"]
  }
}
```

## Memory

- **Working memory:** current search results and pending batch operation list.
- **Short-term:** batch scratchpad tracking before/after names for confirmation and rollback reference.
- **Long-term (per user):** naming/organization conventions learned over time (e.g., preferred date format in filenames), frequently used folders/tags.
- **Retrieval policy:** re-search live storage each time rather than caching a stale file index, to avoid acting on outdated file lists.

## Workflow

1. `search_files` matching the stated criteria (folder, type, date range).
2. For content-dependent tasks (e.g., rename by actual title), `read_file_content` on each candidate (bounded to what's needed, e.g., just the title/first page).
3. Build the proposed before/after list (renames, moves, tags).
4. Present the full list for confirmation before any write action.
5. On confirmation, execute each `rename_file`/`move_file` call, batching within the configured limit.
6. Report a summary of what changed, with any files skipped/failed and why.

## Example Conversation

```
User: Find all PDFs in Downloads from the last 2 weeks and rename them using their actual
titles instead of the random download names.

Agent (action): search_files(folder="Downloads", file_type="pdf", modified_after="2026-06-25")
Observation: 7 files found (e.g., "download_3f8a2.pdf", "file(2).pdf", ...)

Agent (action): read_file_content(file_id="f1") -> title: "2026 Tax Guide"
Agent (action): read_file_content(file_id="f2") -> title: "Q2 Board Deck"
... (5 more)

Agent: Here's the proposed renaming for 7 PDFs:
- download_3f8a2.pdf -> "2026 Tax Guide.pdf"
- file(2).pdf -> "Q2 Board Deck.pdf"
- ... (5 more)
Proceed with all 7?

User: Yes, all of them.

Agent (action): rename_file(file_id="f1", new_name="2026 Tax Guide.pdf", confirm=true)
Agent (action): rename_file(file_id="f2", new_name="Q2 Board Deck.pdf", confirm=true)
... (5 more)

Agent: Renamed all 7 PDFs successfully.
```

## Limitations

- Content-based operations (summarize, rename-by-title) depend on files being text-extractable; scanned images without OCR won't yield readable titles.
- Cross-provider operations (e.g., moving between two different cloud storage accounts) require both to be connected/authorized.
- Bulk operations are capped per batch to limit blast radius of mistakes - very large libraries need multiple confirmed batches.
- No built-in version history/undo beyond the backend's native trash/recycle capability.

## Future Improvements

- Add duplicate-file detection via content hashing/similarity.
- Add automatic folder-structure suggestions based on content clustering.
- Add OCR fallback for scanned documents.
- Add scheduled cleanup runs (e.g., weekly Downloads triage) via the scheduling system.
