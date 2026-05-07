/**
 * dlrs_OpportunityTrigger
 *
 * Generated-style trigger for DLRS (Declarative Lookup Rollup Summaries).
 * Delegates all logic to the DLRS managed package service.
 *
 * This trigger supports the Account_Total_D1_Points_Annual rollup:
 *   Opportunity.Points_This_Year__c → SUM → Account.Total_D1_Points_Annual__c
 *
 * If an Opportunity trigger already exists in your org, merge this handler call
 * into it rather than deploying a second trigger on the same object.
 */
trigger dlrs_OpportunityTrigger on Opportunity (
    before insert, before update, before delete,
    after insert, after update, after delete, after undelete
) {
    dlrs.RollupService.triggerHandler();
}
