---
name: delete-comment
description: Audit and remove comments from handwritten Dart and Mason Dart templates, move design decisions into ADRs, track implementation shortcuts, and shrink the comment lint baseline. Use when asked to run /delete-comment or perform a comment cleanup.
---

# Delete comments

Read the comment section of [RULES.md](../../../RULES.md) and honor the requested
scope. The default is handwritten Dart in the template and its Mason Dart
sources. Leave generated code and nested apps outside the audit.

1. Run `dart run tool/comment_lint.dart --inventory` from the project root.
   Count comment-only lines separately from inline comments and directives.
2. Review each comment in source context. Delete tautologies and stale claims.
   Delete excuses for implementation shortcuts and file a concrete issue in the
   authorized tracker. Move important design decisions into an ADR in
   `docs/adr/`. Preserve compiler directives and Mason section tags, even
   when a tag shares a line with deleted prose.
3. Run `dart run tool/comment_lint.dart --prune` and then the lint without
   arguments. Keep the baseline shrinking. Verify formatting, relevant tests,
   and Mason generation when touching a brick.
4. Report the lines removed, baseline remaining, ADRs, and issue links.
