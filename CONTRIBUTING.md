# Adding a project

1. Pick the collection for its domain, or start a new one: `collection-NN-<domain>/` with a `README.md` and a `shared/` lab environment.
2. Copy `templates/project/` to `collection-NN-<domain>/epNN-<short-name>/`.
3. Fill in the README lab: what the agent does, the build steps, a run on a real fault, and the boundary test. Every output shown comes from a real run.
4. Ship the safety profile: an identity file, the agent's tool settings, a `boundary-test.sh`, and the "What this does not give you" section.
5. Add the project to the collection README's table, and the count to the root README.
6. Run the README top to bottom on a fresh lab environment before opening the pull request.

Never commit credentials: kubeconfigs, tokens and run transcripts are in `.gitignore`.
