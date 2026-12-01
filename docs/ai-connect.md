# CR Servers Deploy and AI Connect on the same site

[← Documentation](README.md)

Both write to the same folder, so pick one per site. Each deploy uploads **`.htcrservers-deploy.json`** (repository, commit, ref, time; turn off with `deploy_marker: false`). The marker names the tool as `"crservers-static-deploy"`, this project's earlier name; AI Connect matches that value, so it has not changed. Apache never serves `.ht*` files, so it stays private. When it's there, AI Connect tells the user that the site is published from GitHub and that changes made through the assistant will be replaced by the next deploy.


- **AI Connect protects files changed outside it.** After a CR Servers Deploy upload, AI Connect refuses to publish over, or undo, the files that changed (it reports a conflict instead of overwriting work it didn't make).
- **CR Servers Deploy overwrites whatever is in the repo**, including changes an assistant published, on the next push.

If a site moves from one to the other, say so in the repo README, and stop the deploy workflow (or remove AI Connect's access in the client area) for the tool you no longer use.
