# Databricks

Files for the [Databricks page](https://dev.kevel.com/docs/querying-with-ai-databricks) of the guide. Follow the steps there.

| File | Used in | Purpose |
| :--- | :--- | :--- |
| `genie-space.json` | Step 2 | Genie agent definition: the nine model tables, the metric definitions and query rules, example queries, and join definitions |
| `column-descriptions.sql` | Step 2, optional | A description for every column of every model |
| `hosted-agent/run-query.sh` | Users without a Databricks account | Runs one read-only query through the SQL Statement Execution API and saves the result to a local file |

Before use, replace `<catalog>` and `<schema>` in `genie-space.json` and `column-descriptions.sql` with your own.
