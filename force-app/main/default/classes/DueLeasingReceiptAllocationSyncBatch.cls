/***
Class       : DueLeasingReceiptAllocationSyncBatch
Author      : Bloom Holding
Description : It creates Receipt Allocation for today's due receipt with due payment plan schedule
TestClass   : DueLeasingReceiptAllocationSyncBatchTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version              Date                Details
1       1.1                  16-12-2026          Retry receipts with Verify Date in the last N days (Custom Label
                                                 LeasingReceiptSAPRetryDays), skip receipts in progress, and send a
                                                 receipt only when all its invoices are posted
****************************************************************************************************************/
public  class DueLeasingReceiptAllocationSyncBatch implements Database.Batchable<SObject>, Schedulable {
    public DueLeasingReceiptAllocationSyncBatch() {

    }

    public Database.QueryLocator start (Database.BatchableContext BC){
        Date toDate = Date.today();
        Date fromDate = toDate.addDays(-getRetryDays());
        String query =
            'Select Id, SendtoSAP__c, LeasingOrder__c, LeasingOrder__r.IntegrationMessage__c, LeasingReceiptAcknowledgment__c '+
            'FROM LeasingReceiptAllocation__c WHERE InvoiceDocNo__c != Null ' +
            'AND LeasingReceiptAcknowledgment__r.SAPDocumentNumber__c = null '+
            'AND LeasingOrder__r.IntegrationStatus__c NOT IN (\'In Progress\', \'Failed\') '+
            'AND LeasingReceiptAcknowledgment__r.OnHold__c = false '+
            'AND LeasingReceiptAcknowledgment__r.Withdrawal__c = false '+
            'AND LeasingReceiptAcknowledgment__r.Replacement__c = false '+
            'AND LeasingReceiptAcknowledgment__r.IntegrationStatus__c != \'In Progress\' '+
            'AND LeasingReceiptAcknowledgment__r.VerifyDate__c >= :fromDate '+
            'AND LeasingReceiptAcknowledgment__r.VerifyDate__c <= :toDate '+
            'ORDER BY LeasingReceiptAcknowledgment__c';
         return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<LeasingReceiptAllocation__c> allocations) {
        Set<Id> receiptIds = new Set<Id>();
        for(LeasingReceiptAllocation__c allocation : allocations){
            receiptIds.add(allocation.LeasingReceiptAcknowledgment__c);
        }
        // A receipt with any invoice not yet posted in SAP is skipped; it is retried on the next run
        Set<Id> readyReceiptIds = LeasingReceiptAcknowledgementService.getInstance().getReceiptIdsWithAllInvoicesPosted(receiptIds);

        List<LeasingReceiptAllocation__c> allocationsToSync = new List<LeasingReceiptAllocation__c>();
        for(LeasingReceiptAllocation__c allocation : allocations){
            if(readyReceiptIds.contains(allocation.LeasingReceiptAcknowledgment__c) && allocation.LeasingOrder__r.IntegrationMessage__c != null){
                allocation.SendtoSAP__c = true;
                allocationsToSync.add(allocation);
            }
        }
        LeasingReceiptAllocationService.getInstance().updateLeasingReceiptAllocations(allocationsToSync);
    }

    public void finish(Database.BatchableContext bc){

    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new DueLeasingReceiptAllocationSyncBatch(), 20);
    }

    // Number of past days (by receipt Verify Date) to retry. Blank or invalid label = 0 (today only, the old behaviour).
    @TestVisible
    private static Integer getRetryDays() {
        try {
            String retryDaysStr = Label.LeasingReceiptSAPRetryDays;
            if (String.isNotBlank(retryDaysStr)) {
                Integer days = Integer.valueOf(retryDaysStr.trim());
                return days > 0 ? days : 0;
            }
        } catch (Exception ex) {
            System.debug(LoggingLevel.WARN, 'Invalid LeasingReceiptSAPRetryDays label: ' + ex.getMessage());
        }
        return 0;
    }
}