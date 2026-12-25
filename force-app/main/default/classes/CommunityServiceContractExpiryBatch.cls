/*****************************************************************************************
Class       : CommunityServiceContractExpiryBatch
Author      : Samiksha Mahajan
Description : Sends Community Service Contract expiry reminder emails to BFM/BAM teams
Created Date: 29 Oct 2026
******************************************************************************************/
public class CommunityServiceContractExpiryBatch implements Database.Batchable<SObject>, Schedulable  {
    private static final String MTD_BFM_TEMPLATE_ID = 'BFMCommunityServiceContractEmailId';
    private static final String MTD_BAM_TEMPLATE_ID = 'BAMCommunityServiceContractEmailId';
    private static final String MTD_NO_REPLY_EMAIL_ID = 'BloomNoReplySalesOWEmailId';
   private static final String BFM_EMAIL = 'BFMEmail';
    private static final String BAM_EMAIL = 'community@bloomholding.com';
   
    
    // Fetch contracts whose reminder date is today
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date todayDate = Date.today();
        return Database.getQueryLocator([SELECT Id, Name, Community__c, ValidTo__c,Notification__c, ResponsibleTeam__c,Status__c, ReminderDate__c,
                   LastReminderExpiryDate__c FROM CommunityServiceContract__c WHERE ValidTo__c != null AND Notification__c != null
                   AND ResponsibleTeam__c != null AND Status__c = 'Valid' AND ReminderDate__c = :todayDate]);
    }
    // Process eligible contracts
    public void execute(Database.BatchableContext bc,List<SObject> scope) {
        List<CommunityServiceContract__c> contracts = new List<CommunityServiceContract__c>();
        for (SObject record : scope) {
            contracts.add((CommunityServiceContract__c) record);
        }
        MetadataService metadataService = MetadataService.getInstance();
        EmailService emailService = EmailService.getInstance();
        // Retrieve email configuration
        Id noReplyOWDId = metadataService.getAppSettingTextValue(MTD_NO_REPLY_EMAIL_ID);
        Id bfmTemplateId = metadataService.getAppSettingTextValue(MTD_BFM_TEMPLATE_ID);
        Id bamTemplateId = metadataService.getAppSettingTextValue(MTD_BAM_TEMPLATE_ID);

        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
        List<CommunityServiceContract__c> contractsToUpdate = new List<CommunityServiceContract__c>();
        // Prepare emails for each contract
        for (CommunityServiceContract__c contract : contracts) {
            // Prevent duplicate reminders for the same expiry date
            if (contract.LastReminderExpiryDate__c == contract.ValidTo__c) {
                continue;
            }
            String recipientEmail;
            Id templateId;
            // Select recipient and template based on Responsible Team
            if (contract.ResponsibleTeam__c == 'BFM') {
                recipientEmail = BFM_EMAIL;
                templateId = bfmTemplateId;
            } else if (contract.ResponsibleTeam__c == 'BAM') {
                recipientEmail = BAM_EMAIL;
                templateId = bamTemplateId;
            } 
            List<String> recipients = new List<String>{ recipientEmail };
            // Prepare email using existing EmailService
            Messaging.SingleEmailMessage email = emailService.getSingleEmailMessageWithoutTargetObjectId(templateId,noReplyOWDId,contract.Id,recipients,null,null);
            if (email != null) {
                emailList.add(email);
                contractsToUpdate.add(new CommunityServiceContract__c(Id = contract.Id,LastReminderExpiryDate__c =contract.ValidTo__c));
            }
        }
        // Send emails and update reminder tracking
        if (!emailList.isEmpty()) {
            try {
                emailService.sendEmail(emailList);
                if (!contractsToUpdate.isEmpty()) { 
                     Database.SaveResult[] results = Database.update(contractsToUpdate, false);
                    for (Integer i = 0; i < results.size(); i++) {
                        if (!results[i].isSuccess()) {
                            System.debug(
                                LoggingLevel.ERROR,
                                'Failed to update reminder date for contract: '
                                + contractsToUpdate[i].Id
                                + ' Error: '
                                + results[i].getErrors()[0].getMessage()
                            );
                        }
                    }
                }

            } catch (Exception e) {
                System.debug(
                    LoggingLevel.ERROR,
                    'Community Service Contract expiry email error: '
                    + e.getMessage()
                    + ' | Stack Trace: '
                    + e.getStackTraceString()
                );
            }
        }
    }

    // Batch completion
    public void finish(Database.BatchableContext bc) {
        System.debug('Community Service Contract expiry reminder batch completed.');
}
        public void execute(SchedulableContext sc) {
            Database.executeBatch(new CommunityServiceContractExpiryBatch(),200);
    }
}