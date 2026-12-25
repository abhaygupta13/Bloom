/***
Class       : LeasingOrderTaskReminderBatch
Author      : Bloom Holding
Description : Reminds the Leasing Officer by email when the contract was signed more than 24 hours ago
              and the finance sync task is not created yet
TestClass   : LeasingOrderTaskReminderBatchTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version              Date                Details
1       1.1                  22-12-2026          Skip orders already synced to SAP (IntegrationStatus__c = Success),
                                                 check only the 'Sync leasing order' task instead of any task
2       1.2                  22-12-2026          Same filters as the Leasing Officer Activity Report: only orders never sent to SAP
                                                 (IntegrationStatus__c blank), contract signed, lease type New/Renewal/Termination
****************************************************************************************************************/
public class LeasingOrderTaskReminderBatch implements Database.Batchable<SObject> {
    private static final string MTD_NO_REPLY_LEASING_OWEID_SETTING { get { return 'BloomNoReplyLeasingOWEmailId'; } }
    private static final string TASK_REMINDER_EMAIL_TEMPLATE_ID { get { return 'LeasingReminderEmailTemplateId'; } }
    // Subject of the sync task created in LeasingOrderController.createFinanceTask
    private static final String SYNC_TASK_SUBJECT = 'Sync leasing order%';

    public Database.QueryLocator start(Database.BatchableContext bc) {

        Datetime twentyFourHoursAgo = System.now().addHours(-24);

        return Database.getQueryLocator([
            SELECT Id,
                   Name,
                   OwnerId,
                   Owner.Email,
                   LeasingContractSignedDate__c
            FROM LeasingOrder__c
            WHERE LeasingContractSignedDate__c != NULL
            AND LeasingContractSignedDate__c <= :twentyFourHoursAgo
            AND Status__c NOT IN ('Cancelled', 'Terminated')
            AND LeasingOrderDataMigrationUniqueKey__c = Null
            AND IntegrationStatus__c = NULL
            AND isLeasingContractSigned__c = TRUE
            AND LeaseType__c IN ('New', 'Renewal', 'Termination')
        ]);
    }

    @TestVisible
    private static List<LeasingOrder__c> getOrdersWithoutSyncTask(List<LeasingOrder__c> scope) {

        Set<Id> leasingOrderIds = new Set<Id>();

        for(LeasingOrder__c lo : scope){
            leasingOrderIds.add(lo.Id);
        }

        // Get all leasing orders having the finance sync task
        Map<Id, Integer> taskCountMap = new Map<Id, Integer>();

        for(AggregateResult ar : [
            SELECT WhatId whatId,
                   COUNT(Id) total
            FROM Task
            WHERE WhatId IN :leasingOrderIds
            AND TaskSubtype = 'Task'
            AND Subject LIKE :SYNC_TASK_SUBJECT
            GROUP BY WhatId
        ]){
            taskCountMap.put(
                (Id)ar.get('whatId'),
                (Integer)ar.get('total')
            );
        }

        List<LeasingOrder__c> ordersWithoutSyncTask = new List<LeasingOrder__c>();
        for(LeasingOrder__c lo : scope){
            if(!taskCountMap.containsKey(lo.Id)){
                ordersWithoutSyncTask.add(lo);
            }
        }
        return ordersWithoutSyncTask;
    }

    public void execute(Database.BatchableContext bc, List<LeasingOrder__c> scope) {

        // Id emailTemplateId = [
        //     SELECT Id
        //     FROM EmailTemplate
        //     WHERE Name = 'Leasing Order Task Reminder'
        //     LIMIT 1
        // ].Id;

        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        MetadataService objMetadataService = MetadataService.getInstance();
        Id noReplySalesITOWDId = objMetadataService.getAppSettingTextValue(MTD_NO_REPLY_LEASING_OWEID_SETTING );
        Id taskReminderEmailTemplateId = objMetadataService.getAppSettingTextValue(TASK_REMINDER_EMAIL_TEMPLATE_ID);

        for(LeasingOrder__c lo : getOrdersWithoutSyncTask(scope)){

            Messaging.SingleEmailMessage email = EmailService.getInstance().getSingleEmailMessageWithoutTargetObjectId(
                                                            taskReminderEmailTemplateId,
                                                            noReplySalesITOWDId,
                                                            lo.Id,
                                                            new List<String>{lo.owner.email},
                                                            null,
                                                            null
                                                        );
            emails.add(email);
        }

        if(!emails.isEmpty() && !test.isRunningTest()){
            Messaging.sendEmail(emails);
        }
    }

    public void finish(Database.BatchableContext bc){

    }
}