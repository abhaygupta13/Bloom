/*****************************************************************************************
Class       : LeasingSurveyBatch
Author      : Rushikesh Jadhav
Description : Batch and Schedulable class to trigger Leasing Surveys (New and Renewal) 
              for Leasing Orders whose Leasing Start Date was 5 days ago, contract is signed,
              and synced with SAP.
Test Class  : LeasingSurveyBatchTest
Created Date: 05 October 2026
*****************************************************************************************/
public class LeasingSurveyBatch implements Database.Batchable<SObject>, Database.Stateful, Schedulable {
    private static final String STATUS_LEASED = 'Leased';
    private String customQuery;

    public LeasingSurveyBatch() {}

    public LeasingSurveyBatch(String customQuery) {
        this.customQuery = customQuery;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        if (String.isNotBlank(this.customQuery)) {
            return Database.getQueryLocator(this.customQuery);
        }
        Date targetStartDate = Date.today().addDays(-5);
        return Database.getQueryLocator([
            SELECT Id, Account__c, Account__r.PersonEmail, LeasingStartDate__c, Status__c
            FROM LeasingOrder__c
            WHERE Status__c = :STATUS_LEASED
              AND LeasingStartDate__c = :targetStartDate
              AND Account__c != null
              AND isLeasingContractSigned__c = true
              AND LeasingSAPContractId__c != null
              AND PropertyUsage__c = 'Residential'
        ]);
    }

    public void execute(Database.BatchableContext bc, List<LeasingOrder__c> leasingOrders) {
        Set<Id> eligibleOrderIds = new Set<Id>();
        for (LeasingOrder__c lo : leasingOrders) {
            eligibleOrderIds.add(lo.Id);
        }
        if (!eligibleOrderIds.isEmpty()) {
            SurveyHandler.sendLeasingSurvey(eligibleOrderIds);
        }
    }

    public void finish(Database.BatchableContext bc) {
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new LeasingSurveyBatch(), 200);
    }
}