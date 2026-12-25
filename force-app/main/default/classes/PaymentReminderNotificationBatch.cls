/*****************************************************************************************
Class       : PaymentReminderNotificationBatch
Author      : Dhanraj Poojary
Description : Batch to send payment reminder notification of Payment Installments
Test Class  : PaymentReminderNotificationBatchTest
Created Date: 30 DEC 2024 
*****************************************************************************************/

public class PaymentReminderNotificationBatch implements Database.Batchable<sObject>, Schedulable{
    private static final string MTD_OWE_NO_REPLY_BLOOM_SALES_ID { get { return 'BloomNoReplySalesOWEmailId'; } }
    private static final string MTD_INSTALLMENT_FIRST_PAYMENT_REMINDER_NOTIFICATION_EMAIL_TEMPLATE_ID { get { return 'InstallmentFirstPaymentReminderETId'; } }
    private static final string MTD_INSTALLMENT_SECOND_PAYMENT_REMINDER_NOTIFICATION_EMAIL_TEMPLATE_ID { get { return 'InstallmentSecondPaymentReminderETId'; } }
    private static final string MTD_INSTALLMENT_THIRD_PAYMENT_REMINDER_NOTIFICATION_EMAIL_TEMPLATE_ID { get { return 'InstallmentThirdPaymentReminderETId'; } }
    private static final string MTD_PHPP_PAYMENT_REMINDER_NOTIFICATION_EMAIL_TEMPLATE_ID { get { return 'PHPPPaymentReminderETId'; } }
    private static final string MTD_SALES_ORDER_STATUS_VALUE { get { return 'ActiveSalesOrderStatus'; } }
    private static final string POST_HANDOVER_VALUE { get { return 'Post Handover Installment'; } }
    private static final string LEGAL_STATUS_VALUE { get { return 'LegalStatusValues'; } }
    
    public Database.QueryLocator start(Database.BatchableContext bc) { 
        MetadataService objMetadataService = MetadataService.getInstance();
        String salesOrderStatusValue = objMetadataService.getAppSettingTextValue(MTD_SALES_ORDER_STATUS_VALUE);
        List<String> salesOrderStatusValueList = salesOrderStatusValue.split(',');
        String legalStatusValue = objMetadataService.getAppSettingTextValue(LEGAL_STATUS_VALUE);
        List<String> legalStatusValueList = legalStatusValue.split(',');
        
        String query = 'SELECT Id, Name, Description__c, SalesOrder__r.Unit__r.Project__r.Name, SalesOrder__r.Unit__r.Name, SalesOrder__r.Account__c, SalesOrder__r.Account__r.Name, SalesOrder__r.Account__r.isPersonAccount, SalesOrder__r.Account__r.PersonContactId, SalesOrder__r.Account__r.PersonContact.Name, SalesOrder__r.Account__r.NameinArabic__c, SalesOrder__r.Contact__c, SalesOrder__r.Contact__r.Name, SalesOrder__r.Status__c, PendingAmount__c, InstallmentDate__c, Due_Date__c, SalesOrder__r.Unit__r.Project__c, SalesOrder__r.Unit__r.Project__r.FirstPaymentReminder__c, SalesOrder__r.Unit__r.Project__r.SecondPaymentReminder__c, ' +
            'SalesOrder__r.Unit__r.Project__r.ThirdPaymentReminder__c, SalesOrder__r.Unit__r.Project__r.ProjectNameArabic__c, InstallmentNumber__c, SalesOrder__r.Unit__r.Project__r.SendPaymentReminder__c,SalesOrder__r.Unit__r.Project__r.SendInstallmentPaymentReminder__c,SalesOrder__r.Unit__r.Project__r.SendPHPPPaymentReminder__c,Type__c,SalesOrder__r.Account__r.PersonContact.Email,SalesOrder__r.Contact__r.Email,OutstandingAmount__c ' +
            'FROM InstallmentLines__c WHERE SalesOrder__r.Status__c IN :salesOrderStatusValueList ' +
            'AND Due_Date__c != null AND Due_Date__c >= TODAY AND Due_Date__c <= NEXT_N_DAYS:40 AND OutstandingAmount__c > 0 AND InstallmentNumber__c != 1 AND Type__c != \'Down Payment\' AND Type__c != \'Handover\' ' +
            'AND SalesOrder__r.Account__r.Legal_Status__c NOT IN : legalStatusValueList AND SalesOrder__r.LegalStatus__c NOT IN : legalStatusValueList AND SalesOrder__r.Unit__r.DoNotSendPaymentReminder__c = FALSE ' +
            'AND SalesOrder__r.Account__c != null AND SalesOrder__r.Unit__r.Project__r.SendPaymentReminder__c = TRUE';
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext bc, List<InstallmentLines__c> scope) {
        MetadataService objMetadataService = MetadataService.getInstance();
        EmailService objEmailService = EmailService.getInstance();
        SalesOrderService objSalesOrderService = SalesOrderService.getInstance();
        
        // Retrieve email template IDs and settings
        Id bloomNoReplySalesOWEId = objMetadataService.getAppSettingTextValue(MTD_OWE_NO_REPLY_BLOOM_SALES_ID);
        Id installmentFirstPaymentReminderETId = objMetadataService.getAppSettingTextValue(MTD_INSTALLMENT_FIRST_PAYMENT_REMINDER_NOTIFICATION_EMAIL_TEMPLATE_ID);
        Id installmentSecondPaymentReminderETId = objMetadataService.getAppSettingTextValue(MTD_INSTALLMENT_SECOND_PAYMENT_REMINDER_NOTIFICATION_EMAIL_TEMPLATE_ID);
        Id installmentThirdPaymentReminderETId = objMetadataService.getAppSettingTextValue(MTD_INSTALLMENT_THIRD_PAYMENT_REMINDER_NOTIFICATION_EMAIL_TEMPLATE_ID);
        Id phppPaymentReminderETId = objMetadataService.getAppSettingTextValue(MTD_PHPP_PAYMENT_REMINDER_NOTIFICATION_EMAIL_TEMPLATE_ID);
        
        List<Messaging.SingleEmailMessage> msgList = new List<Messaging.SingleEmailMessage>();
        Date currentDate = Date.today();
        
        EmailTemplate firstReminderTemplate = objEmailService.getEmailTemplateById(installmentFirstPaymentReminderETId);
        EmailTemplate secondReminderTemplate = objEmailService.getEmailTemplateById(installmentSecondPaymentReminderETId);
        EmailTemplate thirdReminderTemplate = objEmailService.getEmailTemplateById(installmentThirdPaymentReminderETId);
        EmailTemplate phppReminderTemplate = objEmailService.getEmailTemplateById(phppPaymentReminderETId);
        
        Set<Id> salesOrderIds = new Set<Id>();
        for (InstallmentLines__c pi : scope) {
            salesOrderIds.add(pi.SalesOrder__c);
        }
        
        Map<Id, SalesOrder__c> jointOwnerMap = new Map<Id, SalesOrder__c>(objSalesOrderService.getJointOwnersBySOIds(salesOrderIds));
        
        for (InstallmentLines__c pi : scope) {
            if (pi.Due_Date__c == null || pi.SalesOrder__r.Unit__r.Project__r == null) {
                continue;
            }
            Boolean shouldSendReminder;
            
            if (pi.Type__c == POST_HANDOVER_VALUE) {
                shouldSendReminder = pi.SalesOrder__r.Unit__r.Project__r.SendPHPPPaymentReminder__c == true;
            } else {
                shouldSendReminder = pi.SalesOrder__r.Unit__r.Project__r.SendInstallmentPaymentReminder__c  == true;
            }
            
            if (!shouldSendReminder) {
                continue;
            }

            Date dueDate = pi.Due_Date__c;
            Date firstReminderDate;
            Date secondReminderDate;
            Date thirdReminderDate;
            
            Integer firstDays = pi.SalesOrder__r.Unit__r.Project__r.FirstPaymentReminder__c != null ? Integer.valueOf(pi.SalesOrder__r.Unit__r.Project__r.FirstPaymentReminder__c) : null;      
            Integer secondDays = pi.SalesOrder__r.Unit__r.Project__r.SecondPaymentReminder__c != null ? Integer.valueOf(pi.SalesOrder__r.Unit__r.Project__r.SecondPaymentReminder__c) : null;
            Integer thirdDays = pi.SalesOrder__r.Unit__r.Project__r.ThirdPaymentReminder__c != null ? Integer.valueOf(pi.SalesOrder__r.Unit__r.Project__r.ThirdPaymentReminder__c) : null;
            
            if (firstDays != null) firstReminderDate = dueDate.addDays(-firstDays);
            if (secondDays != null) secondReminderDate = dueDate.addDays(-secondDays);
            if (thirdDays != null) thirdReminderDate = dueDate.addDays(-thirdDays);
            
            EmailTemplate selectedTemplate;
            String reminderLabel;
            
            if (firstReminderDate != null && currentDate == firstReminderDate) {
                selectedTemplate = (pi.Type__c == POST_HANDOVER_VALUE) ? phppReminderTemplate : firstReminderTemplate; 
                reminderLabel = 'First';
            } else if (secondReminderDate != null && currentDate == secondReminderDate) {
                selectedTemplate = (pi.Type__c == POST_HANDOVER_VALUE) ? phppReminderTemplate : secondReminderTemplate;
                reminderLabel = 'Second';
            } else if (thirdReminderDate != null && currentDate == thirdReminderDate) {
                selectedTemplate = (pi.Type__c == POST_HANDOVER_VALUE) ? phppReminderTemplate : thirdReminderTemplate;
                reminderLabel = 'Third';
            }
            
            if (selectedTemplate != null) {
                for (RecipientInfo recipient : getRecipients(pi, jointOwnerMap)) {
                    Messaging.SingleEmailMessage emailMsg = getEmailContent(pi, selectedTemplate, bloomNoReplySalesOWEId, reminderLabel, recipient);
                    if (emailMsg != null) {
                        msgList.add(emailMsg);
                    }
                }
            }
        }
        
        objEmailService.sendEmail(msgList);
        
    }
    
    public Messaging.SingleEmailMessage getEmailContent(InstallmentLines__c pi,EmailTemplate emailTemplate,Id bloomNoReplySalesOWEId,String reminderLabel,RecipientInfo recipient) {
        if (pi == null || pi.Due_Date__c == null || recipient == null || recipient.contactId == null || String.isBlank(recipient.email)) {
            return null;
        }
        Id contactId = pi.SalesOrder__r.Account__r.isPersonAccount? pi.SalesOrder__r.Account__r.PersonContactId: pi.SalesOrder__r.Contact__c;
        Messaging.SingleEmailMessage mail = Messaging.renderStoredEmailTemplate(emailTemplate.Id,recipient.contactId,pi.Id);
        String body = mail.getHtmlBody();
        String subject = mail.getSubject();
        Datetime dt = Datetime.newInstance(pi.Due_Date__c.year(),pi.Due_Date__c.month(),pi.Due_Date__c.day());
        String formattedDate = dt.format('dd-MM-yyyy');
        
        body = body.replace('[Project_Name]', pi.SalesOrder__r.Unit__r.Project__r.Name != null ? pi.SalesOrder__r.Unit__r.Project__r.Name : '')
            .replace('[Project_Name_Arabic]', pi.SalesOrder__r.Unit__r.Project__r.ProjectNameArabic__c != null ? pi.SalesOrder__r.Unit__r.Project__r.ProjectNameArabic__c : '')
            .replace('[Unit_Name]', pi.SalesOrder__r.Unit__r.Name != null ? pi.SalesOrder__r.Unit__r.Name : '')
            .replace('[Pending_Amount]', pi.OutstandingAmount__c != null ? String.valueOf(pi.OutstandingAmount__c) : '')
            .replace('[Installment_Date]', formattedDate != null ? formattedDate : '')
            .replace('[Installment_Date_Arabic]', formattedDate != null ? formattedDate : '');
        
        if (pi.Type__c == POST_HANDOVER_VALUE) {
            body = body.replace('[PHPP_Body_Header]', getDynamicSubject(pi, reminderLabel));
        } else {
            body = body.replace('[Installment_Body_Header]', getDynamicInstallmentHeader(pi, reminderLabel));
        }
        if (reminderLabel == 'First') {
            body = body.replace('[Payment_Concern_Deadline]', getPaymentConcernDeadline(pi));
        }
        mail.setHtmlBody(body);
        if (pi.Type__c == POST_HANDOVER_VALUE) {
            subject = getDynamicSubject(pi, reminderLabel);
        } else {
            subject = subject
                .replace('[Project_Name]', pi.SalesOrder__r.Unit__r.Project__r.Name != null ? pi.SalesOrder__r.Unit__r.Project__r.Name : '')
                .replace('[Unit_Name]', pi.SalesOrder__r.Unit__r.Name != null ? pi.SalesOrder__r.Unit__r.Name : '')
                .replace('[Project_Name_Arabic]', pi.SalesOrder__r.Unit__r.Project__r.ProjectNameArabic__c != null ? pi.SalesOrder__r.Unit__r.Project__r.ProjectNameArabic__c : '');
        }
        mail.setSubject(subject);
        mail.setTargetObjectId(recipient.contactId);
        mail.setSaveAsActivity(true);
        mail.setOrgWideEmailAddressId(bloomNoReplySalesOWEId);
        return mail;
    }
    
    public void finish(Database.BatchableContext bc){
    }
    
    // Scheduling the batch
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new PaymentReminderNotificationBatch(), 10);
    }
    
    public String getDynamicSubject(InstallmentLines__c pi, String reminderLabel) {
        if (pi.Due_Date__c == null) return '';
        Datetime dt = Datetime.newInstance(pi.Due_Date__c.year(), pi.Due_Date__c.month(), pi.Due_Date__c.day());
        String monthName = dt.format('MMMM');
        String year = dt.format('yyyy');
        String projectName = pi.SalesOrder__r.Unit__r.Project__r.Name != null ? pi.SalesOrder__r.Unit__r.Project__r.Name : '';
        return projectName + ' | ' + reminderLabel + ' Payment Reminder | ' + monthName + ' ' + year + ' Installment';
    }
    
    public String getDynamicInstallmentHeader(InstallmentLines__c pi, String reminderLabel) {
        if (pi.Due_Date__c == null) return '';
        Datetime dt = Datetime.newInstance(pi.Due_Date__c.year(),pi.Due_Date__c.month(),pi.Due_Date__c.day());
        String monthName = dt.format('MMMM');
        String year = dt.format('yyyy');
        String projectName = pi.SalesOrder__r.Unit__r.Project__r.Name != null ? pi.SalesOrder__r.Unit__r.Project__r.Name : '';
        String headerText;
        if (reminderLabel == 'First') {
            headerText = 'Your Upcoming Installment';
        } else if (reminderLabel == 'Second') {
            headerText = 'Second Reminder on Your Upcoming Installment';
        } else if (reminderLabel == 'Third') {
            headerText = 'Final Reminder on Your Upcoming Installment';
        }
        return headerText + ' | ' + projectName + ' | ' + monthName + ' ' + year;
    }
    
    public String getPaymentConcernDeadline(InstallmentLines__c pi) {
        if (pi == null || pi.Due_Date__c == null) {
            return '';
        }
        Date deadlineDate = Date.newInstance(pi.Due_Date__c.year(),pi.Due_Date__c.month(),15);
        Datetime deadlineDateTime = Datetime.newInstance(deadlineDate,Time.newInstance(0, 0, 0, 0));
        return deadlineDateTime.format('dd-MM-yyyy');
    }
    
    public class RecipientInfo {
        public Id contactId;
        public String email;
    }
    
    private List<RecipientInfo> getRecipients(InstallmentLines__c pi, Map<Id, SalesOrder__c> jointOwnerMap) {
        List<RecipientInfo> result = new List<RecipientInfo>();
        Set<String> seenEmails = new Set<String>();
        Account primary = pi.SalesOrder__r.Account__r;
        
        // Primary
        Contact primaryContact = primary.isPersonAccount ? primary.PersonContact : pi.SalesOrder__r.Contact__r;
        Id primaryContactId    = primary.isPersonAccount ? primary.PersonContactId : pi.SalesOrder__r.Contact__c;
        if (primaryContact != null && primaryContactId != null && String.isNotBlank(primaryContact.Email)) {
            RecipientInfo r = new RecipientInfo();
            r.contactId = primaryContactId;
            r.email     = primaryContact.Email.trim().toLowerCase();
            seenEmails.add(r.email);
            result.add(r);
        }
        
        // Joint owners
        SalesOrder__c so = jointOwnerMap.get(pi.SalesOrder__c);
        if (so != null && so.Joint_OwnersSalesOrder__r != null) {
            for (JointOwner__c jo : so.Joint_OwnersSalesOrder__r) {
                Account a = jo.Account__r;
                if (a == null || jo.Account__c == pi.SalesOrder__r.Account__c) continue;
                if (!a.IsPersonAccount || a.PersonContactId == null || String.isBlank(a.PersonEmail)) continue;
                
                String email = a.PersonEmail.trim().toLowerCase();
                if (!seenEmails.add(email)) continue;   // skip duplicate emails
                
                RecipientInfo r = new RecipientInfo();
                r.contactId = a.PersonContactId;
                r.email     = email;
                result.add(r);
            }
        }
        return result;
    }
}