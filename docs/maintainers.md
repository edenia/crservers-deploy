# Maintainers

[← Documentation](README.md)

Notes for the people who publish this repository. If you only use the workflow, you do not need this page.

To release, see [Versioning](versioning.md).

## This repository is public: no customer details

Everything here can be read by anyone, and a commit message or pull request description cannot be cleaned up afterwards. Never name a customer, a customer's domain, a hosting account or a customer's site in:

- commit messages, branch names and tags
- pull request titles, descriptions and review comments
- issues
- docs, code comments, tests and fixtures

Write `example.com`, `ACCOUNT`, `DOMAIN` or "a customer site" instead. If a fix came out of one customer's problem, describe the problem, not the customer. Details that identify a customer belong in the support ticket.

## Publishing (Edenia)

Canonical remote:

`git@github.com:edenia/crservers-deploy.git`

### Repo already exists on GitHub (empty or with a README)

From your local clone of this directory:

```bash
cd crservers-deploy
git remote add origin git@github.com:edenia/crservers-deploy.git   # skip if origin already set
git branch -M main
git add -A && git status
git commit -am "CR Servers Deploy reusable workflow"   # if you have local changes
git push -u origin main
git tag v2 && git push origin v2
```

If GitHub created a first commit (for example a default `README.md`) and `git push` is rejected, run `git fetch origin` and either merge with `git pull origin main --allow-unrelated-histories` and resolve conflicts, or coordinate with your team before any force push.

### Create the repo from scratch with GitHub CLI

```bash
cd crservers-deploy
git init
git add .
git commit -m "CR Servers Deploy reusable workflow"
gh repo create edenia/crservers-deploy --public --source=. --remote=origin --push
git tag v2 && git push origin v2
```

Use a **public** repo if customer sites live in other GitHub orgs or accounts; otherwise callers cannot resolve `uses: edenia/crservers-deploy/...` unless you rely on Enterprise or org access you already control.
