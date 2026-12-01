# Large deploys

[← Documentation](README.md)

FTPS sends 50 to 120 files a minute on iwx41, depending on how far GitHub's runner is from the server, because each file needs several round trips and its own encrypted data connection. A change to 12,000 pages takes 100 to 240 minutes. The estimates below assume the slow end, 60 files a minute.

FTP-Deploy-Action saves its sync state only when it finishes. Above about 10 minutes of estimated upload (600 files, or fewer with large files), the workflow therefore sends the change first, over one FTP session, and saves the state on the server every 250 files:

1. **Measure the upload.** If the whole upload folder would take under about 10 minutes, the two steps below are skipped and the deploy runs as it always has.
2. **List files for a large upload.** A dry run of the action writes its own file list, with the exclude rules applied. The batch step uploads only from that list, so `private/**`, `.env` files and `protected_paths` stay out the same way as in any other deploy.
3. **Upload large change in batches.** New files go first, then replaced ones. Nothing is deleted yet, so pages keep working while the upload is partial.
4. **Deploy via FTP.** The action finds those files already in place, deletes what left the site and writes the final state.

If the change can't fit, the run warns at the start. It stops about 10 minutes before the limit, fails with "The upload did not finish" and reports how many files were sent. **Re-run the failed job** (or push again) to continue; files already sent are not sent again. To finish in one run, raise the limit:

```yaml
with:
  deploy_timeout_minutes: 180
```

`clean_deploy` can't resume: it empties the folder and hands the whole upload to the action, so a run that hits the limit starts over. The run warns up front when that's expected. The same applies to any upload the action is running when the limit hits; the job summary says so.

Deletes aren't saved along the way or counted in the estimate. A change that removes tens of thousands of files can reach the limit in the action's final pass; a re-run repeats the deletes and skips files already gone. If it can't finish within the limit, raise `deploy_timeout_minutes`.

`dry_run: true` reports how many files would upload and whether that fits the limit, without changing anything.

`test/large-deploy.sh` runs all of this against a local FTPS server with the real action.
