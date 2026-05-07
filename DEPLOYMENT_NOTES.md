# D1 Points Tracking — Deployment Notes

## Prerequisites
- Salesforce CLI installed (`sf` or `sfdx`)
- SFDX auth to your sandbox org
- DLRS managed package installed in the org (handle separately — see below)

## Before You Deploy

### Verify field API names
Open Setup → Object Manager → Client Project in your sandbox and confirm:
- Object API name is exactly `Client_Project__c`
- The points field API name is `Points__c` (if different, update both flow files)
- The account lookup field is `Account__c` (if different, update both flow files)

The following fields may already exist. If so, the deploy will update their metadata
(add picklist values, help text, etc.) without breaking existing data:
- `Status__c` — new values Pending/Cancelled/Delivered will be ADDED
- `Project_Category__c` — 4 values will be added; rename Ad Hoc manually after deploy
- `Delivery_Date__c` — help text will be added
- `Points__c` — included in case it doesn't exist; skip if it already does

## Deploy to Sandbox

```bash
# Authenticate to your sandbox (first time)
sf org login web --instance-url https://test.salesforce.com --alias d1-sandbox

# Validate first (dry run — no changes made)
sf project deploy validate --target-org d1-sandbox --source-dir force-app

# Deploy
sf project deploy start --target-org d1-sandbox --source-dir force-app
```

## What Gets Deployed

### Account Fields (new)
| Field | Type | Notes |
|-------|------|-------|
| `Total_D1_Points_Annual__c` | Number (18,0) | Target for DLRS rollup |
| `D1_Points_Used__c` | Number (18,2) | Incremented by Flow |
| `D1_Points_Remaining__c` | Formula (Number) | Total minus Used |
| `D1_Usage_Percent__c` | Formula (Percent) | Used / Total |

### Client_Project__c Fields (new or updated)
| Field | Type | Notes |
|-------|------|-------|
| `Status__c` | Picklist | Pending, Cancelled, Delivered |
| `Project_Category__c` | Picklist | 4 point-bearing categories |
| `Points_Deducted__c` | Checkbox | Deduction guard flag |
| `Delivery_Date__c` | Date | With help text for Custom Survey |
| `Points__c` | Number | Comment out if already exists |

### Validation Rule
- `Delivery_Date_Required_For_Delivered` on `Client_Project__c`

### Flows (both Active after deploy)
1. **D1_Project_Deduction_Flag** (Before-Save) — sets the `Points_Deducted__c` flag when Status → Pending or Cancelled
2. **D1_Project_Points_Deduction** (After-Save) — updates `D1_Points_Used__c` on Account when the flag changes

## After Deployment — Manual Steps

### 1. Rename picklist value
In Setup → Object Manager → Client_Project__c → Fields → Project_Category__c:
- Rename `Ad Hoc` (if it exists) to `Datassential Custom Solutions Project`
- Verify all 4 values are present

### 2. Configure DLRS (cannot be deployed via metadata)
DLRS must be configured manually in Setup. See Implementation Guide Section 5 for full settings.

**Quick reference:**
- Parent: Account → Child: Opportunity
- Relationship field: `AccountId`
- Aggregate field: `Points_This_Year__c` → SUM
- Target field: `Total_D1_Points_Annual__c`
- Filter: `StageName = 'Closed Won' AND Contract_Start_Date__c <= TODAY AND Contract_End_Date__c >= TODAY`
- Mode: Realtime
- Trigger fields: StageName, Points_This_Year__c, Contract_Start_Date__c, Contract_End_Date__c, AccountId
- After saving: click "Manage Child Trigger" → Deploy

### 3. Backfill data
See Implementation Guide Section 9 for the full backfill checklist.

### 4. Run DLRS Recalculate All
After backfill, run DLRS "Calculate" on the rollup to seed all Account totals.

## Deploy to Production
Use the same commands but switch `--alias` to your production org alias.
Always validate first (`sf project deploy validate`) and run the full test plan (Section 10 of the Implementation Guide) in sandbox before pushing to production.
