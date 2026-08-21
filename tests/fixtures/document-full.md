# Document Config

docs_folder: /tmp/test-docs
sync_branches: [main, develop]
docs_repo: git@github.com:org/docs.git

## Documentation Rules

- Document architectural decisions with rationale — what was decided and why
- Keep a data model section current with key entities and their fields
- Log API contract changes (endpoints added, modified, or removed)
- Note third-party service dependencies and why they were chosen
- Record non-obvious bug fixes with a short root cause note
- Do not document internal implementation details — only interfaces and decisions
