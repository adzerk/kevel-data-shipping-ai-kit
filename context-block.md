# Kevel Data Shipping query context (V3 models)

## Environment (fill in)
- SQL dialect:
- Database / schema:
- Tables: request=, decision=, selection=, auction=, impression=, click=,
  conversion=, custom_event=, userdb=
- Reporting time zone:

## Models and keys
Request(RequestId) -> Decision(DecisionId, RequestId)
Decision -> Auction(AuctionId, DecisionId; bids in Bids JSON array)
Decision -> Selection(SelectionId, DecisionId, DecisionIdx)
Decision -> Impression(Id, ImpressionId, DecisionId, DecisionIdx)
Impression -> Click(Id, ClickId, ImpressionId)
Decision -> Conversion(Id, ConversionId, DecisionId, DecisionIdx; EventId 1 view, 2 click, 3 s2s)
Decision -> Custom Event(Id, CustomEventId, DecisionId, DecisionIdx)
UserDB(Id, UserKey) joins on UserKey.
One ad slot = DecisionId + DecisionIdx.

## Metrics
- Impressions = SUM(ImpressionCount) on impression
- Clicks = SUM(ClickCount) on click where ClickBuckets JSON Unique.Value is true
- Revenue = (SUM(impression.Revenue) + SUM(click.Revenue)) / 1000000
- Purchases = SUM(CustomEventCount) on conversion where EventId = 3
- GMV = SUM(Gmv) / 1000000 on conversion
- CTR = clicks / impressions; ROAS = GMV / revenue
- To match Kevel reporting by day, group by the date of ImpressionCreatedOn
  and scan a wider EventCreatedOn range to include late events.

## Rules
1. Always filter a half-open EventCreatedOn range. If the tables hold more
   than one network, also filter NetworkId (a string).
2. Never use IsLastModified as event time. Never range-filter the dt string.
3. Revenue and Gmv are multiplied by 1,000,000.
4. Use the count columns, not COUNT(*), for impressions, clicks, purchases.
5. Parse json-typed columns with the dialect's JSON functions.
6. If tables are loaded from files, deduplicate on Id (AuctionId on auction)
   keeping the latest IsLastModified.
7. Select only needed columns. Add LIMIT to exploratory queries.
8. Timestamps are UTC.
9. Always output the complete query, and state which date (event or request)
   the result is grouped by.
10. If the question needs a column or metric not defined here, say so
    instead of guessing.
