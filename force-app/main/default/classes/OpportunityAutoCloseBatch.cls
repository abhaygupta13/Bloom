/*****************************************************************************************
Class       : OpportunityAutoCloseBatch
Author      : Dhanraj Poojary
Description : Batch to close opportunity without Sales Order
Test Class  : OpportunityAutoCloseBatchTest
Created Date: 16 JUL 2025
*****************************************************************************************/

public without sharing class OpportunityAutoCloseBatch implements Database.Batchable<SObject>, Schedulable {

    private static final string MTD_OPPORTUNITY_AUTO_CLOSE_DAYS_VALUE { get { return 'OpportunityAutoCloseDays'; } }
    private static final String MTD_NO_REPLY_OWEID_SETTING { get { return 'BloomNoReplyOWEmailId'; } }
    private static final String MTD_LEAD_MANAGEMENT_EMAIL { get { return 'LeadManagementEmail'; } }
    private static final String MTD_HEAD_OF_SALES_EMAIL { get { return 'headOfSalesEmail'; } }
    private static final String MTD_OPPORTUNITY_SLA_REMINDER_1_TEMPLATE { get { return 'OpportunitySLAReminder1EmailTemplate'; } }
    private static final String MTD_OPPORTUNITY_SLA_REMINDER_2_TEMPLATE { get { return 'OpportunitySLAReminder2EmailTemplate'; } }
    private static final String MTD_OPPORTUNITY_SLA_BREACH_TEMPLATE { get { return 'OpportunitySLABreachEmailTemplate'; } }
    private static final String MTD_DEFAULT_BUSINESS_HOURS_ID { get { return 'DefaultBusinessHoursId'; } }
    private static final String TASK_SUBJECT_OPPORTUNITY_CLOSURE { get { return 'SM - Opportunity Closure Follow Up'; } }
    private static final String TASK_COMPLETED_DESCRIPTION { get { return 'Completed Task by automation'; } }
    private static final String TASK_COMPLETED_STATUS { get { return 'Completed'; } }
    private static final String FIRST_REMINDER_SENT { get { return 'First Reminder Sent'; } }
    private static final String SECOND_REMINDER_SENT { get { return 'Second Reminder Sent'; } }
    private static final String STAGE_CLOSED_LOST { get { return 'Closed Lost'; } }
    private static final String LOSS_REASON_AUTO_CLOSED { get { return 'Auto Closed'; } }
    private static final String LOSS_COMMENTS_NO_SALES_ORDER { get { return 'No Sales Order was created in last 30 days'; } }
    private static final String LOSS_COMMENTS_SLA_BREACHED { get { return 'Opportunity Closure SLA breached (30 working days)'; } }
    private static final String TOKEN_CUSTOMER_NAME { get { return '[Customer Name]'; } }
    private static final String TOKEN_CONTACT_NUMBER { get { return '[Contact Number]'; } }
    private static final String TOKEN_LEAD_DATE_TIME { get { return '[Date - Time]'; } }
    private static final String TOKEN_INQUIRY { get { return '[Inquiry Details]'; } }
    private static final String LEAD_DATE_TIME_FORMAT { get { return 'dd/MM/yyyy, h:mm a'; } }
    private static final String DUBAI_TIME_ZONE { get { return 'Asia/Dubai'; } }
    private static final Integer FIRST_REMINDER_DAYS_BEFORE_BREACH = 7;
    private static final Integer SECOND_REMINDER_DAYS_BEFORE_BREACH = 1;

    public Database.QueryLocator start(Database.BatchableContext bc) {
        MetadataService objMetadataService = MetadataService.getInstance();
        Integer autoCloseDays = objMetadataService.getAppSettingNumberValue(MTD_OPPORTUNITY_AUTO_CLOSE_DAYS_VALUE);
        Date firstReminderDate = System.today().addDays(-(autoCloseDays - FIRST_REMINDER_DAYS_BEFORE_BREACH));
        return Database.getQueryLocator([
            SELECT Id, StageName, CreatedDate, Owner.Email, Lead__r.Name, toLabel(Lead__r.MobileCountryCode__c), Lead__r.MobilePhoneNumber__c,
            Lead__r.CreatedDateTime__c, Lead__r.Description,
            (SELECT Id FROM OpportunityUnitsOpportunity__r LIMIT 1),
            (SELECT Id, SLADateTime__c, SLAReminderSent__c, SalesSLAReminder__c, SLABreachSent__c, Description, Status, BusinessHours__c
             FROM Tasks WHERE Subject = :TASK_SUBJECT_OPPORTUNITY_CLOSURE AND Status = 'Open' AND SLADateTime__c != NULL LIMIT 1)
            FROM Opportunity
            WHERE OpportunityType__c != 'Leasing'
            AND StageName NOT IN ('Closed Lost', 'Closed Won')
            AND CreatedDate < :firstReminderDate
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Opportunity> scope) {
        MetadataService objMetadataService = MetadataService.getInstance();
        EmailService objEmailService = EmailService.getInstance();
        BusinessHoursService objBHService = BusinessHoursService.getInstance();
        Integer autoCloseDays = objMetadataService.getAppSettingNumberValue(MTD_OPPORTUNITY_AUTO_CLOSE_DAYS_VALUE);
        Date autoCloseDate = System.today().addDays(-autoCloseDays);
        Id defaultBHId = objMetadataService.getAppSettingTextValue(MTD_DEFAULT_BUSINESS_HOURS_ID);
        Id noReplyOWDId = objMetadataService.getAppSettingTextValue(MTD_NO_REPLY_OWEID_SETTING);
        String leadManagementEmailId = objMetadataService.getAppSettingTextValue(MTD_LEAD_MANAGEMENT_EMAIL);
        String headOfSalesEmailId = objMetadataService.getAppSettingTextValue(MTD_HEAD_OF_SALES_EMAIL);
        Id reminder1TemplateId = objMetadataService.getAppSettingTextValue(MTD_OPPORTUNITY_SLA_REMINDER_1_TEMPLATE);
        Id reminder2TemplateId = objMetadataService.getAppSettingTextValue(MTD_OPPORTUNITY_SLA_REMINDER_2_TEMPLATE);
        Id breachTemplateId = objMetadataService.getAppSettingTextValue(MTD_OPPORTUNITY_SLA_BREACH_TEMPLATE);
        List<String> headOfSalesEmails = String.isNotBlank(headOfSalesEmailId) ? new List<String>{ headOfSalesEmailId } : new List<String>();
        List<String> leadManagementEmails = String.isNotBlank(leadManagementEmailId) ? new List<String>{ leadManagementEmailId } : new List<String>();
        Datetime now = System.now();

        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
        List<Task> updateTasks = new List<Task>();
        List<Opportunity> oppsToUpdate = new List<Opportunity>();

        for (Opportunity opp : scope) {
            Boolean hasNoSalesOrder = opp.OpportunityUnitsOpportunity__r == null || opp.OpportunityUnitsOpportunity__r.isEmpty();
            if (opp.Tasks == null || opp.Tasks.isEmpty()) {
                if (hasNoSalesOrder && opp.CreatedDate.date() < autoCloseDate) {
                    oppsToUpdate.add(new Opportunity(Id = opp.Id, StageName = STAGE_CLOSED_LOST, LossReason__c = LOSS_REASON_AUTO_CLOSED, LossComments__c = LOSS_COMMENTS_NO_SALES_ORDER));
                }
                continue;
            }

            Task objTask = opp.Tasks[0];
            Id businessHoursId = objTask.BusinessHours__c != null ? objTask.BusinessHours__c : defaultBHId;
            List<String> salesManagerEmails = String.isNotBlank(opp.Owner.Email) ? new List<String>{ opp.Owner.Email } : new List<String>();

            if (now >= objTask.SLADateTime__c) {
                if (!objTask.SLABreachSent__c) {
                    List<String> ccEmails = new List<String>(salesManagerEmails);
                    ccEmails.addAll(leadManagementEmails);
                    addEmail(emailList, objEmailService, breachTemplateId, noReplyOWDId, opp, headOfSalesEmails, ccEmails);
                    objTask.SLABreachSent__c = true;
                    if (hasNoSalesOrder) {
                        oppsToUpdate.add(new Opportunity(Id = opp.Id, StageName = STAGE_CLOSED_LOST, LossReason__c = LOSS_REASON_AUTO_CLOSED, LossComments__c = LOSS_COMMENTS_SLA_BREACHED));
                        completeTask(objTask);
                    }
                    updateTasks.add(objTask);
                }
            } else if (now >= objBHService.getPastBusinessDate(businessHoursId, objTask.SLADateTime__c, SECOND_REMINDER_DAYS_BEFORE_BREACH)) {
                if (!objTask.SLAReminderSent__c) {
                    List<String> ccEmails = new List<String>(headOfSalesEmails);
                    ccEmails.addAll(leadManagementEmails);
                    addEmail(emailList, objEmailService, reminder2TemplateId, noReplyOWDId, opp, salesManagerEmails, ccEmails);
                    objTask.SalesSLAReminder__c = SECOND_REMINDER_SENT;
                    objTask.SLAReminderSent__c = true;
                    updateTasks.add(objTask);
                }
            } else if (now >= objBHService.getPastBusinessDate(businessHoursId, objTask.SLADateTime__c, FIRST_REMINDER_DAYS_BEFORE_BREACH)) {
                if (String.isBlank(objTask.SalesSLAReminder__c)) {
                    List<String> ccEmails = new List<String>(headOfSalesEmails);
                    ccEmails.addAll(leadManagementEmails);
                    addEmail(emailList, objEmailService, reminder1TemplateId, noReplyOWDId, opp, salesManagerEmails, ccEmails);
                    objTask.SalesSLAReminder__c = FIRST_REMINDER_SENT;
                    updateTasks.add(objTask);
                }
            }
        }

        objEmailService.sendEmail(emailList);
        OpportunityService.getInstance().updateOpportunitiesWithoutTrigger(oppsToUpdate);
        ActivityService.getInstance().updateTasksWithoutTrigger(updateTasks);
    }

    public void finish(Database.BatchableContext bc) {

    }

    // Scheduling the batch
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new OpportunityAutoCloseBatch(), 200);
    }

    private static void addEmail(List<Messaging.SingleEmailMessage> emailList, EmailService objEmailService, Id templateId, Id orgWideEmailId,
                                 Opportunity opp, List<String> toEmails, List<String> ccEmails) {
        if (templateId != null && !toEmails.isEmpty()) {
            Messaging.SingleEmailMessage mail = objEmailService.getSingleEmailMessageWithoutTargetObjectId(templateId, orgWideEmailId, opp.Id, toEmails, ccEmails, null);
            emailList.add(objEmailService.replaceTokens(mail, getLeadTokens(opp)));
        }
    }

    // Lightning templates cannot merge fields through Lead__r, so the lead details are filled in here
    private static Map<String, String> getLeadTokens(Opportunity opp) {
        Lead objLead = opp.Lead__r;
        String countryCode = objLead != null && String.isNotBlank(objLead.MobileCountryCode__c) ? objLead.MobileCountryCode__c + ' ' : '';
        return new Map<String, String>{
            TOKEN_CUSTOMER_NAME => objLead != null && objLead.Name != null ? objLead.Name : '',
            TOKEN_CONTACT_NUMBER => objLead != null && objLead.MobilePhoneNumber__c != null ? countryCode + objLead.MobilePhoneNumber__c : '',
            TOKEN_LEAD_DATE_TIME => objLead != null && objLead.CreatedDateTime__c != null ? objLead.CreatedDateTime__c.format(LEAD_DATE_TIME_FORMAT, DUBAI_TIME_ZONE) : '',
            TOKEN_INQUIRY => objLead != null && objLead.Description != null ? objLead.Description : ''
        };
    }

    private static void completeTask(Task objTask) {
        objTask.Description = TASK_COMPLETED_DESCRIPTION;
        objTask.Status = TASK_COMPLETED_STATUS;
        objTask.CompletedDateTime__c = System.now();
    }
}