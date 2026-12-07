# oracle-a1-launcher

Retries creating an Oracle Cloud Always Free A1.Flex instance continuously (each run chains the next; cron is a backstop) until capacity frees up.
On success it opens an issue (so the owner gets an email) and disables its own schedule.
All account identifiers and the API key live in repository secrets.
