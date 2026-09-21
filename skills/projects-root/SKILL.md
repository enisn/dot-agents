---
name: projects-root
description: Use /home/enisn/Documents/Projects as the default parent directory when creating a standalone software project, proof of concept, prototype, demo, sandbox, or cloned repository. Do not use for work inside an existing project or when the user specifies another destination.
---

# Projects Root

Use `/home/enisn/Documents/Projects` as the default parent directory for standalone software projects on this computer.

## Place New Projects

- Give every new project, POC, prototype, demo, sandbox, sample app, or repository its own descriptive child directory under `/home/enisn/Documents/Projects`.
- Never place project files directly in `/home/enisn/Documents/Projects`.
- Derive a concise folder name from the name the user provides. When cloning, use the repository basename unless the user requests another name.
- Create the parent directory if it is missing. Work from the dedicated project directory and report its absolute path to the user.
- Before using an existing target directory, inspect it. Reuse it only when it is clearly the intended project and doing so will preserve its contents. Do not silently overwrite or merge unrelated work.

## Clone Repositories

Clone repositories into `/home/enisn/Documents/Projects/<repository-name>`, never into the Projects directory itself. Preserve the user's requested clone options, branch, and directory name when provided.

## Respect Context and Overrides

- An explicit destination in the current request overrides this default.
- Keep an existing project in its current location. Do not move or duplicate it merely to satisfy this convention.
- When the user asks for a POC or experiment as part of an existing project, keep it within that project when the context makes that intent clear.
- Do not use the Projects directory for unrelated documents, exports, or temporary analysis files.
- If filesystem access to the Projects directory is unavailable, request the required access instead of silently creating the project elsewhere.
