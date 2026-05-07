# D1 Points Tracking — Project Notes

## Test plan (TC-01 through TC-07)

Run against `d1-sandbox`. Fresh test Account with a timestamp suffix. Records left in place for inspection. Executed via Apex Anonymous.

### Field-name substitution (important)

The plan as written uses `Opportunity.Points_This_Year__c`. That field does not exist on this org's Opportunity. The deployed DLRS rollup `Account_Total_D1_Points_Annual` aggregates `Opportunity.Current_Year_Points__c`, which is a formula:

```
Current_Year_Points__c = CASE(Which_Year__c,
  "Year 1", Year_1_Points__c,
  "Year 2", Year_2_Points__c,
  "Year 3", Year_3_Points__c,
  0)
Which_Year__c = "Year " & TEXT(FLOOR((TODAY - Contract_Start_Date__c) / 364) + 1)
```

All test setups use `Contract_Start_Date__c = TODAY-30`, which puts every Opp in Year 1, so the test populates `Year_1_Points__c` to drive `Current_Year_Points__c`.

### Test cases

**TC-01** — Single Closed Won Opp rolls up correctly
Setup: Create Account `D1 Test [timestamp]`. Create Opp: AccountId=test, StageName=Closed Won, Contract_Start_Date__c=TODAY-30, Contract_End_Date__c=TODAY+335, Year_1_Points__c=5000.
Assert: `Account.Total_D1_Points_Annual__c = 5000`

**TC-02** — Multiple Opps sum correctly
Setup: Add 2 more Closed Won Opps on same account, active contracts: Year_1_Points__c=3000 and 2000.
Assert: `Account.Total_D1_Points_Annual__c = 10000`

**TC-03** — Expired contract excluded
Setup: Add Opp: Closed Won, Contract_End_Date__c=TODAY-1, Year_1_Points__c=4000.
Assert: total still 10000

**TC-04** — Future contract excluded
Setup: Add Opp: Closed Won, Contract_Start_Date__c=TODAY+30, Year_1_Points__c=2000.
Assert: total still 10000

**TC-05** — Stage change removes Opp from rollup
Setup: Change TC-01 Opp StageName to Closed Lost.
Assert: `Account.Total_D1_Points_Annual__c = 5000` (drops by 5000)

**TC-06** — Points field update recalculates
Setup: Edit TC-02 first Opp, Year_1_Points__c 3000 → 4500.
Assert: `Account.Total_D1_Points_Annual__c = 6500` (5000 removed in TC-05, so 4500+2000)
Known risk: rollup's `dlrs__RelationshipCriteriaFields__c` does not include Year_1_Points__c, so the realtime recalc may not auto-fire.

**TC-07** — Client Project Pending deducts points
Setup: Create Client_Project__c: Account__c=test, Project_Category__c=Custom Survey, Points__c=1000, Status__c=Pending.
Assert: `Account.D1_Points_Used__c = 1000`, `Account.D1_Points_Remaining__c = Total - 1000`, project's `Points_Deducted__c = true`.

## Org-specific facts useful for future sessions

- DLRS in this org uses the CMT version `dlrs__LookupRollupSummary2__mdt`. The legacy `dlrs__LookupRollupSummary__c` exists but has zero records.
- DLRS recalc is wired through `OpportunityRenewalTrigger`, which calls `dlrs.RollupService.triggerHandler()` across all 7 events while preserving its `OpportunityRenewalService.createRenewals(...)` call on after-update.
- `Client_Project__c.Account__c` is the lookup the deduction flows use. The object also has `Opportunity__c`, used by a separate, pre-existing per-category points system.
- An older `OpportunityTrigger` from the managed `ia_crm` package is also active. It is opaque to source control; do not try to consolidate.
