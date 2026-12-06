# oracle-a1-launcher

Retries creating an Oracle Cloud Always Free A1.Flex instance every 5 minutes until capacity frees up.
On success it opens an issue (so the owner gets an email) and disables its own schedule.
All account identifiers and the API key live in repository secrets.
