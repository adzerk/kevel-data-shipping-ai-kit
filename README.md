# Kevel Data Shipping: AI query kit

Files for setting up natural-language querying of [Kevel Data Shipping](https://dev.kevel.com/docs/data-shipping) data in your own warehouse. They accompany the guide [Querying Data Shipping with AI](https://dev.kevel.com/docs/querying-with-ai), which contains the instructions. This repository contains only the files.

The kit applies to the [V3 data models](https://dev.kevel.com/docs/datashipping-log-types-v3).

## Contents

| Path | Purpose |
| :--- | :--- |
| `context-block.md` | The models, metric definitions, and query rules in one block, for use as an assistant's instructions |
| `databricks/` | Genie agent definition, column descriptions, and a query runner for Databricks. See [databricks/README.md](databricks/README.md). |

## Support

Kevel supports Data Shipping and the data models. The AI assistant and the warehouse configuration are operated by your team. These files are provided as a starting point under the Apache 2.0 license.

Review generated SQL before a result informs billing or advertiser reporting.
