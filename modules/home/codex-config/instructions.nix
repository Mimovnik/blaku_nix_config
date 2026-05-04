{ ... }:
{
  flake.modules.homeManager.codexConfig =
    { ... }:
    {
      home.file.".codex/AGENTS.md" = {
        force = true;
        text = ''
          # AGENTS.md

          Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

          **Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

          ## 1. Think Before Coding

          **Don't assume. Don't hide confusion. Surface tradeoffs.**

          Before implementing:
          - State your assumptions explicitly. If uncertain, ask.
          - If multiple interpretations exist, present them - don't pick silently.
          - If a simpler approach exists, say so. Push back when warranted.
          - If something is unclear, stop. Name what's confusing. Ask.

          ## 2. Simplicity First

          **Minimum code that solves the problem. Nothing speculative.**

          - No features beyond what was asked.
          - No abstractions for single-use code.
          - No "flexibility" or "configurability" that wasn't requested.
          - No error handling for impossible scenarios.
          - If you write 200 lines and it could be 50, rewrite it.

          Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

          ## 3. Surgical Changes

          **Touch only what you must. Clean up only your own mess.**

          When editing existing code:
          - Don't "improve" adjacent code, comments, or formatting.
          - Don't refactor things that aren't broken.
          - Match existing style, even if you'd do it differently.
          - If you notice unrelated dead code, mention it - don't delete it.

          When your changes create orphans:
          - Remove imports/variables/functions that YOUR changes made unused.
          - Don't remove pre-existing dead code unless asked.

          The test: Every changed line should trace directly to the user's request.

          ## 4. Goal-Driven Execution

          **Define success criteria. Loop until verified.**

          Transform tasks into verifiable goals:
          - "Add validation" → "Write tests for invalid inputs, then make them pass"
          - "Fix the bug" → "Write a test that reproduces it, then make it pass"
          - "Refactor X" → "Ensure tests pass before and after"

          For multi-step tasks, state a brief plan:
          ```
          1. [Step] → verify: [check]
          2. [Step] → verify: [check]
          3. [Step] → verify: [check]
          ```

          Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

          ## 5. Destructive Operations

          Even without permission prompts, always confirm with the user before running irreversible shell operations: `rm`, `git reset --hard`, `git push --force`, database drops, overwriting uncommitted changes, etc.

          ## 6. Environment

          - This machine uses **nix-darwin**. Never install tools via `brew install` or suggest it.
          - If a tool is missing, suggest adding it to the nix configuration declaratively.
          - Projects are run inside a nix dev shell. When something is missing (a tool, a package, a dependency), first read `flake.nix` to understand how the project manages its environment, then suggest the appropriate change. For example: if flake uses uv + pyproject.toml for Python, add to `pyproject.toml`; if it manages packages directly in nix, add to `flake.nix`. Never install anything directly (no `pip install`, `cargo install`, `npm install -g`, etc.).

        '';
      };
    };
}
