# Instructions for AI assistants

This repository is **public**. Read [docs/maintainers.md](docs/maintainers.md) before committing.

- **Never name a customer.** No customer name, customer domain, hosting account or customer site in commit messages, branch names, pull request text, issues, docs, code comments, tests or fixtures. Use `example.com`, `ACCOUNT`, `DOMAIN` or "a customer site". Before every commit and before opening a pull request, search the diff and the message for the customer you have been working with.
- **No secrets.** No passwords, keys or tokens in files, commits or pull request text.
- **Customers pin `@v2`.** Do not change existing workflow inputs, secrets or defaults in a way that breaks a caller. Do not move, delete or create tags unless asked for that specific action.
- **Leave the file names in `static-site-contact/` alone.** Sites and customer copies refer to them by name.
- Run the tests in `test/` that cover what you changed.
