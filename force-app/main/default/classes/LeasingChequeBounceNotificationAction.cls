/***
Class       : LeasingChequeBounceNotificationAction
Author      : Rushikesh Jadhav
Description : Invocable Action called from Cheque_Bounced_Reminders Flow to send
              bounced cheque reminder notifications with receipt PDF attachment,
              classifying CC recipients for Residential vs Commercial/Retail.
              Includes automated failure tracking, error reporting, and monitoring alerts.
TestClass   : LeasingChequeBounceNotifyActionTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version    Date          Details
1.      V1.0       21/09/2026    Initial Version (Residential/Commercial classification + PDF attachment)
2.      V1.1       23/10/2026    Removed unused PersonEmail query to prevent FLS runtime exception
3.      V1.2       04/11/2026    Added Activity Task creation under Leasing Order
4.      V1.3       27/11/2026    Added Failure Tracking, Monitoring Summary Report & Alert Notifications to Kannan & Mohanakannan
****************************************************************************************************************/
public without sharing class LeasingChequeBounceNotificationAction {

    private static final String TEMPLATE_FIRST_REMINDER  = 'Cheque_Bounce_Notification_First_Reminder_1770890525775';
    private static final String TEMPLATE_SECOND_REMINDER = 'Cheque_Bounce_Notification_Second_Reminder_1770892952053';
    private static final String TEMPLATE_FINAL_REMINDER  = 'Cheque_Bounce_Notification_Final_Reminder_1770892950434';
    private static final String RECEIPT_DOC_NAME         = 'Leasing Receipt document';
    private static final String NO_REPLY_EMAIL           = 'noreply@bloomholding.com';

    public class BounceNotificationRequest {
        @InvocableVariable(label='Receipt Acknowledgment ID' required=true)
        public Id receiptAckId;

        @InvocableVariable(label='Reminder Type (First, Second, Final)' required=true)
        public String reminderType;
    }

    public class ChequeBounceFailureItem {
        public Id receiptId { get; set; }
        public String receiptName { get; set; }
        public Id orderId { get; set; }
        public String orderName { get; set; }
        public String chequeNumber { get; set; }
        public Decimal chequeAmount { get; set; }
        public String bankName { get; set; }
        public String customerName { get; set; }
        public String reminderType { get; set; }
        public String failureReason { get; set; }

        public ChequeBounceFailureItem(
            Id receiptId, String receiptName,
            Id orderId, String orderName,
            String chequeNumber, Decimal chequeAmount, String bankName,
            String customerName, String reminderType, String failureReason
        ) {
            this.receiptId = receiptId;
            this.receiptName = String.isNotBlank(receiptName) ? receiptName : 'Unknown Receipt';
            this.orderId = orderId;
            this.orderName = String.isNotBlank(orderName) ? orderName : 'N/A';
            this.chequeNumber = String.isNotBlank(chequeNumber) ? chequeNumber : 'N/A';
            this.chequeAmount = chequeAmount != null ? chequeAmount : 0;
            this.bankName = String.isNotBlank(bankName) ? bankName : 'N/A';
            this.customerName = String.isNotBlank(customerName) ? customerName : 'N/A';
            this.reminderType = String.isNotBlank(reminderType) ? reminderType : 'First';
            this.failureReason = String.isNotBlank(failureReason) ? failureReason : 'Unknown Error';
        }
    }

    public class ChequeBounceSummaryReport {
        public Integer totalProcessed { get; set; }
        public Integer totalSent { get; set; }
        public Integer totalSkippedActionTaken { get; set; }
        public List<ChequeBounceFailureItem> failedItems { get; set; }

        public ChequeBounceSummaryReport() {
            this.totalProcessed = 0;
            this.totalSent = 0;
            this.totalSkippedActionTaken = 0;
            this.failedItems = new List<ChequeBounceFailureItem>();
        }

        public Integer totalFailed() {
            return failedItems != null ? failedItems.size() : 0;
        }

        public Boolean hasFailures() {
            return totalFailed() > 0;
        }

        public void addFailedItem(
            Id receiptId, String receiptName,
            Id orderId, String orderName,
            String chequeNumber, Decimal chequeAmount, String bankName,
            String customerName, String reminderType, String failureReason
        ) {
            failedItems.add(new ChequeBounceFailureItem(
                receiptId, receiptName,
                orderId, orderName,
                chequeNumber, chequeAmount, bankName,
                customerName, reminderType, failureReason
            ));
        }
    }

    private class BounceEmailTracker {
        public LeasingReceiptAcknowledgment__c ack;
        public String customerName;
        public String reminderType;
        public Task task;

        public BounceEmailTracker(LeasingReceiptAcknowledgment__c ack, String customerName, String reminderType, Task task) {
            this.ack = ack;
            this.customerName = customerName;
            this.reminderType = reminderType;
            this.task = task;
        }
    }

    @InvocableMethod(label='Send Cheque Bounce Notification' description='Sends cheque bounce reminder email with attached receipt PDF' callout=false)
    public static void sendBounceNotification(List<BounceNotificationRequest> requests) {
        sendBounceNotificationWithReport(requests);
    }

    public static ChequeBounceSummaryReport sendBounceNotificationWithReport(List<BounceNotificationRequest> requests) {
        ChequeBounceSummaryReport report = new ChequeBounceSummaryReport();
        if (requests == null || requests.isEmpty()) {
            return report;
        }

        report.totalProcessed = requests.size();

        try {
            Set<Id> ackIdSet = new Set<Id>();
            for (BounceNotificationRequest req : requests) {
                if (req.receiptAckId != null) {
                    ackIdSet.add(req.receiptAckId);
                } else {
                    report.addFailedItem(null, 'N/A', null, 'N/A', 'N/A', 0, 'N/A', 'N/A', req.reminderType, 'Receipt Acknowledgment ID is null in request');
                }
            }

            if (ackIdSet.isEmpty()) {
                if (report.hasFailures()) {
                    sendFailureAlertEmail(report);
                }
                return report;
            }

            // 1. Fetch Leasing Receipt Acknowledgments with related Order, Account, Project & PM details
            Map<Id, LeasingReceiptAcknowledgment__c> ackMap = new Map<Id, LeasingReceiptAcknowledgment__c>([
                SELECT Id, Name, ChequeNumber__c, Amount__c, BankName__c, ChequeDate__c,
                       ActualBounceReversalDate__c, ReceiptReversalCategory__c, IsBounceChequeActionTaken__c,
                       LeasingOrder__c,
                       LeasingOrder__r.Name,
                       LeasingOrder__r.PropertyUsage__c,
                       LeasingOrder__r.PropertyName__c,
                       LeasingOrder__r.Unit__r.LeasingUnitNumber__c,
                       LeasingOrder__r.Account__c,
                       LeasingOrder__r.Account__r.Name,
                       LeasingOrder__r.Account__r.IsPersonAccount,
                       LeasingOrder__r.Account__r.PersonContactId,
                       LeasingOrder__r.Owner.Email,
                       LeasingOrder__r.Project__r.LeasingProjectManager__r.Email
                FROM LeasingReceiptAcknowledgment__c
                WHERE Id IN :ackIdSet
            ]);

            // 2. Identify Corporate Accounts needing Primary Contact lookup
            Set<Id> corporateAccountIds = new Set<Id>();
            for (LeasingReceiptAcknowledgment__c ack : ackMap.values()) {
                if (ack.LeasingOrder__r?.Account__c != null && !ack.LeasingOrder__r.Account__r.IsPersonAccount) {
                    corporateAccountIds.add(ack.LeasingOrder__r.Account__c);
                }
            }

            Map<Id, Contact> primaryContactByAccountId = new Map<Id, Contact>();
            if (!corporateAccountIds.isEmpty()) {
                for (Contact c : [
                    SELECT Id, Email, AccountId, Name
                    FROM Contact
                    WHERE AccountId IN :corporateAccountIds
                    AND PrimaryContact__c = true
                ]) {
                    primaryContactByAccountId.put(c.AccountId, c);
                }
            }

            // 3. Fetch Email Templates by DeveloperName
            Map<String, Id> templateMap = new Map<String, Id>();
            for (EmailTemplate et : [
                SELECT Id, DeveloperName
                FROM EmailTemplate
                WHERE DeveloperName IN (:TEMPLATE_FIRST_REMINDER, :TEMPLATE_SECOND_REMINDER, :TEMPLATE_FINAL_REMINDER)
            ]) {
                templateMap.put(et.DeveloperName, et.Id);
            }

            // 4. Fetch Org-Wide Email Address
            Id oweaId;
            List<OrgWideEmailAddress> oweaList = [
                SELECT Id
                FROM OrgWideEmailAddress
                WHERE Address = :NO_REPLY_EMAIL
                LIMIT 1
            ];
            if (!oweaList.isEmpty()) {
                oweaId = oweaList[0].Id;
            }

            // 5. Fetch Bounced Receipt PDF attachments
            Map<Id, List<Messaging.EmailFileAttachment>> attachmentsByAckId =
                LeasingReceiptAcknowledgementService.getAttachmentsByAckId(ackIdSet, new List<String>{ RECEIPT_DOC_NAME });

            // 6. Build and send emails
            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
            List<BounceEmailTracker> emailTrackers = new List<BounceEmailTracker>();
            List<Task> activityTasksToInsert = new List<Task>();

            for (BounceNotificationRequest req : requests) {
                if (req.receiptAckId == null) {
                    continue;
                }

                LeasingReceiptAcknowledgment__c ack = ackMap.get(req.receiptAckId);
                if (ack == null) {
                    report.addFailedItem(req.receiptAckId, 'Unknown', null, 'N/A', 'N/A', 0, 'N/A', 'N/A', req.reminderType, 'Receipt Acknowledgment record not found in system or deleted');
                    continue;
                }

                // If action was already taken, do not send further reminders
                if (ack.IsBounceChequeActionTaken__c) {
                    report.totalSkippedActionTaken++;
                    continue;
                }

                String customerName = 'N/A';
                if (ack.LeasingOrder__r?.Account__c != null && String.isNotBlank(ack.LeasingOrder__r.Account__r.Name)) {
                    customerName = ack.LeasingOrder__r.Account__r.Name;
                }

                // Determine template DeveloperName based on reminder type
                String targetTemplateDevName = TEMPLATE_FIRST_REMINDER;
                if (String.isNotBlank(req.reminderType)) {
                    String remLower = req.reminderType.toLowerCase();
                    if (remLower.contains('second')) {
                        targetTemplateDevName = TEMPLATE_SECOND_REMINDER;
                    } else if (remLower.contains('final')) {
                        targetTemplateDevName = TEMPLATE_FINAL_REMINDER;
                    }
                }

                Id templateId = templateMap.get(targetTemplateDevName);
                if (templateId == null) {
                    System.debug(LoggingLevel.WARN, 'Email Template not found for: ' + targetTemplateDevName);
                    report.addFailedItem(
                        ack.Id, ack.Name, ack.LeasingOrder__c, ack.LeasingOrder__r?.Name,
                        ack.ChequeNumber__c, ack.Amount__c, ack.BankName__c, customerName,
                        req.reminderType, 'Email Template not found: ' + targetTemplateDevName
                    );
                    continue;
                }

                // Determine Primary Recipient Contact
                Id contactId;
                String contactEmail;
                if (ack.LeasingOrder__r?.Account__c != null) {
                    if (ack.LeasingOrder__r.Account__r.IsPersonAccount) {
                        contactId = ack.LeasingOrder__r.Account__r.PersonContactId;
                    } else if (primaryContactByAccountId.containsKey(ack.LeasingOrder__r.Account__c)) {
                        Contact pc = primaryContactByAccountId.get(ack.LeasingOrder__r.Account__c);
                        contactId = pc.Id;
                        contactEmail = pc.Email;
                    }
                }

                if (contactId == null) {
                    String failureReason = 'Customer Contact missing';
                    if (ack.LeasingOrder__r?.Account__c == null) {
                        failureReason = 'No Account linked to Leasing Order';
                    } else if (ack.LeasingOrder__r.Account__r.IsPersonAccount) {
                        failureReason = 'PersonContactId missing on Person Account';
                    } else {
                        failureReason = 'No Primary Contact found on Corporate Account';
                    }
                    report.addFailedItem(
                        ack.Id, ack.Name, ack.LeasingOrder__c, ack.LeasingOrder__r?.Name,
                        ack.ChequeNumber__c, ack.Amount__c, ack.BankName__c, customerName,
                        req.reminderType, failureReason
                    );
                    continue;
                }

                if (ack.LeasingOrder__r?.Account__r?.IsPersonAccount == false && String.isBlank(contactEmail)) {
                    report.addFailedItem(
                        ack.Id, ack.Name, ack.LeasingOrder__c, ack.LeasingOrder__r?.Name,
                        ack.ChequeNumber__c, ack.Amount__c, ack.BankName__c, customerName,
                        req.reminderType, 'Corporate Primary Contact has no Email address'
                    );
                    continue;
                }

                // Determine CC list based on Residential vs Retail/Commercial
                Set<String> ccSet = new Set<String>();

                // Always CC Leasing Executive (Owner) and Property Manager
                if (String.isNotBlank(ack.LeasingOrder__r?.Owner?.Email)) {
                    ccSet.add(ack.LeasingOrder__r.Owner.Email.trim());
                }
                if (String.isNotBlank(ack.LeasingOrder__r?.Project__r?.LeasingProjectManager__r?.Email)) {
                    ccSet.add(ack.LeasingOrder__r.Project__r.LeasingProjectManager__r.Email.trim());
                }

                String usage = ack.LeasingOrder__r?.PropertyUsage__c;
                Boolean isCommercialOrRetail = String.isNotBlank(usage) &&
                    (usage.equalsIgnoreCase('Retail') || usage.equalsIgnoreCase('Commercial'));

                if (isCommercialOrRetail) {
                    addEmailsFromLabel(ccSet, Label.CommercialLeaseCCAddress);
                    addEmailsFromLabel(ccSet, Label.ChequeBounceCC);
                } else {
                    addEmailsFromLabel(ccSet, Label.ChequeBounceCC);
                }

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setTemplateId(templateId);
                mail.setWhatId(ack.Id);
                mail.setTargetObjectId(contactId);
                mail.setTreatTargetObjectAsRecipient(true);

                if (!ccSet.isEmpty()) {
                    mail.setCcAddresses(new List<String>(ccSet));
                }

                if (oweaId != null) {
                    mail.setOrgWideEmailAddressId(oweaId);
                }

                if (attachmentsByAckId != null && attachmentsByAckId.containsKey(ack.Id)) {
                    mail.setFileAttachments(attachmentsByAckId.get(ack.Id));
                }

                // Prepare Activity Task under Leasing Order
                Task activityTask;
                if (ack.LeasingOrder__c != null) {
                    String reminderLabel = String.isNotBlank(req.reminderType) ? req.reminderType : 'First';
                    String chequeInfo = String.isNotBlank(ack.ChequeNumber__c) ? ack.ChequeNumber__c : ack.Name;
                    String taskSubject = 'Email: Cheque Bounce Notification (' + reminderLabel + ' Reminder) - ' + chequeInfo;
                    String taskDesc = 'Cheque bounce notification (' + reminderLabel + ' Reminder) sent to tenant for Cheque #' + 
                        (String.isNotBlank(ack.ChequeNumber__c) ? ack.ChequeNumber__c : 'N/A') + 
                        ' on Receipt ' + ack.Name + '.';
                    activityTask = new Task(
                        WhatId = ack.LeasingOrder__c,
                        WhoId = contactId,
                        Subject = taskSubject.abbreviate(255),
                        Description = taskDesc,
                        Status = 'Completed',
                        Priority = 'Normal',
                        ActivityDate = Date.today(),
                        TaskSubtype = 'Email'
                    );
                }

                emailsToSend.add(mail);
                emailTrackers.add(new BounceEmailTracker(ack, customerName, req.reminderType, activityTask));
            }

            // Send emails with allOrNone = false to avoid blocking entire batch if one fails
            if (!emailsToSend.isEmpty()) {
                Messaging.SendEmailResult[] results = Messaging.sendEmail(emailsToSend, false);
                for (Integer i = 0; i < results.size(); i++) {
                    Messaging.SendEmailResult res = results[i];
                    BounceEmailTracker tracker = emailTrackers[i];
                    if (res.isSuccess()) {
                        report.totalSent++;
                        if (tracker.task != null) {
                            activityTasksToInsert.add(tracker.task);
                        }
                    } else {
                        String errDetail = '';
                        for (Messaging.SendEmailError err : res.getErrors()) {
                            errDetail += (String.isNotBlank(errDetail) ? '; ' : '') + err.getMessage();
                        }
                        report.addFailedItem(
                            tracker.ack.Id,
                            tracker.ack.Name,
                            tracker.ack.LeasingOrder__c,
                            tracker.ack.LeasingOrder__r?.Name,
                            tracker.ack.ChequeNumber__c,
                            tracker.ack.Amount__c,
                            tracker.ack.BankName__c,
                            tracker.customerName,
                            tracker.reminderType,
                            'Email delivery error: ' + errDetail
                        );
                    }
                }
            }

            // 7. Insert Activity Tasks under Leasing Order
            if (!activityTasksToInsert.isEmpty()) {
                Database.insert(activityTasksToInsert, false);
            }

            // 8. Dispatch Failure Alert Email to Kannan & Mohanakannan if any reminder failed
            if (report.hasFailures()) {
                sendFailureAlertEmail(report);
            }

        } catch (Exception ex) {
            ErrorLogHandler.logError('LeasingChequeBounceNotificationAction', 'sendBounceNotification', ex, '');
            System.debug(LoggingLevel.ERROR, 'Error in sendBounceNotification: ' + ex.getMessage() + ' at line ' + ex.getLineNumber());
            sendCriticalExceptionAlert(ex, requests);
        }

        return report;
    }

    public static List<String> getSummaryRecipients() {
        List<String> recipients = new List<String>();
        try {
            String labelVal = System.Label.get('', 'ChequeBounceFailureNotificationRecipients', 'en_US');
            if (String.isNotBlank(labelVal)) {
                for (String email : labelVal.split(',')) {
                    if (String.isNotBlank(email)) recipients.add(email.trim());
                }
            }
        } catch (Exception ex) {}
        if (recipients.isEmpty()) {
            recipients.add('kparthasarathy@bloomholding.com');
        }
        return recipients;
    }

    public static List<String> getSummaryCCRecipients() {
        List<String> ccRecipients = new List<String>();
        try {
            String labelVal = System.Label.get('', 'ChequeBounceFailureNotificationCC', 'en_US');
            if (String.isNotBlank(labelVal)) {
                for (String email : labelVal.split(',')) {
                    if (String.isNotBlank(email)) ccRecipients.add(email.trim());
                }
            }
        } catch (Exception ex) {}
        return ccRecipients;
    }

    public static void sendFailureAlertEmail(ChequeBounceSummaryReport report) {
        if (report == null || !report.hasFailures()) {
            return;
        }
        try {
            List<String> toEmails = getSummaryRecipients();
            List<String> ccEmails = getSummaryCCRecipients();
            String formattedDate = Datetime.now().format('dd/MM/yyyy HH:mm');

            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(toEmails);
            if (!ccEmails.isEmpty()) {
                mail.setCcAddresses(ccEmails);
            }
            mail.setSubject('[ALERT] Cheque Bounce Reminder Delivery Failures (' + report.totalFailed() + ') - ' + formattedDate);
            mail.setHtmlBody(buildFailureAlertEmailHtml(report, formattedDate));

            List<OrgWideEmailAddress> oweaList = [
                SELECT Id FROM OrgWideEmailAddress WHERE Address = :NO_REPLY_EMAIL LIMIT 1
            ];
            if (!oweaList.isEmpty()) {
                mail.setOrgWideEmailAddressId(oweaList[0].Id);
            }

            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail }, false);
        } catch (Exception ex) {
            ErrorLogHandler.logError('LeasingChequeBounceNotificationAction', 'sendFailureAlertEmail', ex, '');
            System.debug(LoggingLevel.ERROR, 'Error sending Cheque Bounce failure alert email: ' + ex.getMessage());
        }
    }

    public static String buildFailureAlertEmailHtml(ChequeBounceSummaryReport report, String formattedDate) {
        String baseUrl = URL.getOrgDomainUrl().toExternalForm();

        String html = '<html><head><style>' +
            'body { font-family: Helvetica, Arial, sans-serif; background-color: #f4f6f9; margin: 0; padding: 20px; }' +
            '.container { max-width: 850px; margin: 0 auto; background-color: #ffffff; border-radius: 8px; border: 1px solid #e1e4e8; overflow: hidden; }' +
            '.header { background-color: #0b2545; color: #ffffff; padding: 20px 25px; }' +
            '.content { padding: 25px; }' +
            '.kpi-table { width: 100%; border-collapse: collapse; margin-bottom: 25px; }' +
            '.kpi-card { width: 23%; padding: 15px; border-radius: 6px; text-align: center; }' +
            '.kpi-num { font-size: 24px; font-weight: bold; margin-top: 5px; }' +
            '.detail-table { width: 100%; border-collapse: collapse; font-size: 13px; margin-top: 15px; }' +
            '.detail-table th { background-color: #f1f3f5; color: #333333; text-align: left; padding: 10px; border-bottom: 2px solid #dee2e6; }' +
            '.detail-table td { padding: 10px; border-bottom: 1px solid #e9ecef; }' +
            '.footer { background-color: #f8f9fa; padding: 15px 25px; font-size: 12px; color: #6c757d; border-top: 1px solid #e1e4e8; }' +
            '</style></head><body>' +
            '<div class="container">' +
            '<div class="header">' +
            '<table width="100%"><tr>' +
            '<td><h2 style="margin:0;font-size:20px;">Bloom Holding - Cheque Bounce Reminder Failure Alert</h2><p style="margin:5px 0 0 0;font-size:13px;opacity:0.85;">Date: ' + formattedDate + '</p></td>' +
            '<td align="right"><span style="background-color:#e74c3c;color:#ffffff;padding:4px 10px;border-radius:4px;font-weight:bold;font-size:12px;">ATTENTION REQUIRED</span></td>' +
            '</tr></table>' +
            '</div>' +
            '<div class="content">' +
            '<p style="margin:0 0 15px 0;font-size:14px;color:#333;">Dear Kannan,</p>' +
            '<p style="margin:0 0 20px 0;font-size:14px;color:#555;">The following cheque bounce reminder notification(s) encountered delivery failures and require administrative or leasing officer action:</p>' +
            '<table class="kpi-table"><tr>' +
            '<td class="kpi-card" style="background-color: #e8f4fd; border: 1px solid #b8daff;">' +
            '<div style="font-size:11px;color:#004085;font-weight:bold;text-transform:uppercase;">Total Processed</div>' +
            '<div class="kpi-num" style="color:#004085;">' + (report.totalProcessed != null ? report.totalProcessed : 0) + '</div>' +
            '</td>' +
            '<td width="2%"></td>' +
            '<td class="kpi-card" style="background-color: #d4edda; border: 1px solid #c3e6cb;">' +
            '<div style="font-size:11px;color:#155724;font-weight:bold;text-transform:uppercase;">Successfully Sent</div>' +
            '<div class="kpi-num" style="color:#155724;">' + (report.totalSent != null ? report.totalSent : 0) + '</div>' +
            '</td>' +
            '<td width="2%"></td>' +
            '<td class="kpi-card" style="background-color: #fff3cd; border: 1px solid #ffeeba;">' +
            '<div style="font-size:11px;color:#856404;font-weight:bold;text-transform:uppercase;">Action Taken (Skipped)</div>' +
            '<div class="kpi-num" style="color:#856404;">' + (report.totalSkippedActionTaken != null ? report.totalSkippedActionTaken : 0) + '</div>' +
            '</td>' +
            '<td width="2%"></td>' +
            '<td class="kpi-card" style="background-color: #f8d7da; border: 1px solid #f5c6cb;">' +
            '<div style="font-size:11px;color:#721c24;font-weight:bold;text-transform:uppercase;">Failed / Action Needed</div>' +
            '<div class="kpi-num" style="color:#721c24;">' + report.totalFailed() + '</div>' +
            '</td>' +
            '</tr></table>';

        if (report.hasFailures()) {
            html += '<h3 style="margin:25px 0 10px 0;font-size:15px;color:#721c24;">Failed Bounced Cheque Notifications (' + report.totalFailed() + ')</h3>' +
                '<p style="margin:0 0 10px 0;font-size:13px;color:#666;">Please click on the links below to update customer contacts or verify bounced receipt records:</p>' +
                '<table class="detail-table">' +
                '<thead><tr>' +
                '<th>Receipt #</th>' +
                '<th>Leasing Order</th>' +
                '<th>Customer Name</th>' +
                '<th>Cheque Details</th>' +
                '<th>Reminder</th>' +
                '<th>Failure Reason / Action Needed</th>' +
                '</tr></thead><tbody>';

            for (ChequeBounceFailureItem item : report.failedItems) {
                String recLink = (item.receiptId != null)
                    ? '<a href="' + baseUrl + '/lightning/r/LeasingReceiptAcknowledgment__c/' + item.receiptId + '/view" style="color:#0070d2;font-weight:bold;text-decoration:none;">' + item.receiptName + '</a>'
                    : item.receiptName;

                String orderLink = (item.orderId != null)
                    ? '<a href="' + baseUrl + '/lightning/r/LeasingOrder__c/' + item.orderId + '/view" style="color:#0070d2;text-decoration:none;">' + item.orderName + '</a>'
                    : item.orderName;

                String chequeDetails = '<strong>#' + item.chequeNumber + '</strong><br/><span style="font-size:11px;color:#555;">AED ' + 
                    (item.chequeAmount != null ? item.chequeAmount.format() : '0') + ' | ' + item.bankName + '</span>';

                html += '<tr>' +
                    '<td>' + recLink + '</td>' +
                    '<td>' + orderLink + '</td>' +
                    '<td>' + item.customerName + '</td>' +
                    '<td>' + chequeDetails + '</td>' +
                    '<td><span style="background-color:#e9ecef;padding:2px 6px;border-radius:3px;font-size:11px;">' + item.reminderType + '</span></td>' +
                    '<td><span style="color:#c0392b;font-weight:bold;">' + item.failureReason + '</span></td>' +
                    '</tr>';
            }
            html += '</tbody></table>';
        }

        html += '<p style="margin:25px 0 0 0;font-size:13px;color:#555;">Best Regards,<br/><strong>Bloom Leasing Automation</strong></p>' +
            '</div>' +
            '<div class="footer">' +
            'This is an automated system notification dispatched from Bloom Holding Salesforce CRM. Inquiries can be directed to the Salesforce Applications team.' +
            '</div>' +
            '</div></body></html>';

        return html;
    }

    public static void sendCriticalExceptionAlert(Exception ex, List<BounceNotificationRequest> requests) {
        try {
            List<String> toEmails = getSummaryRecipients();
            List<String> ccEmails = getSummaryCCRecipients();
            String formattedDate = Datetime.now().format('dd/MM/yyyy HH:mm');

            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(toEmails);
            if (!ccEmails.isEmpty()) {
                mail.setCcAddresses(ccEmails);
            }
            mail.setSubject('[CRITICAL] Cheque Bounce Notification Action Runtime Exception - ' + formattedDate);

            String reqInfo = (requests != null) ? 'Total Requests: ' + requests.size() : 'Requests: null';
            String html = '<html><body style="font-family: Arial, sans-serif; padding: 20px;">' +
                '<div style="max-width: 700px; margin: 0 auto; border: 1px solid #f5c6cb; border-radius: 6px; overflow: hidden;">' +
                '<div style="background-color: #721c24; color: white; padding: 15px 20px;">' +
                '<h2 style="margin: 0; font-size: 18px;">CRITICAL: Cheque Bounce Notification Execution Exception</h2>' +
                '</div>' +
                '<div style="padding: 20px; background-color: #ffffff;">' +
                '<p>Dear Kannan,</p>' +
                '<p>An unexpected exception occurred during execution of <code>LeasingChequeBounceNotificationAction.sendBounceNotification</code>:</p>' +
                '<table style="width: 100%; border-collapse: collapse; margin: 15px 0;">' +
                '<tr><td style="padding: 8px; font-weight: bold; background-color: #f8f9fa; width: 140px;">Exception Type:</td><td style="padding: 8px;">' + ex.getTypeName() + '</td></tr>' +
                '<tr><td style="padding: 8px; font-weight: bold; background-color: #f8f9fa;">Error Message:</td><td style="padding: 8px; color: #dc3545; font-weight: bold;">' + ex.getMessage() + '</td></tr>' +
                '<tr><td style="padding: 8px; font-weight: bold; background-color: #f8f9fa;">Line Number:</td><td style="padding: 8px;">' + ex.getLineNumber() + '</td></tr>' +
                '<tr><td style="padding: 8px; font-weight: bold; background-color: #f8f9fa;">Scope Info:</td><td style="padding: 8px;">' + reqInfo + '</td></tr>' +
                '<tr><td style="padding: 8px; font-weight: bold; background-color: #f8f9fa;">Stack Trace:</td><td style="padding: 8px; font-size: 11px; font-family: monospace;">' + ex.getStackTraceString().replace('\n', '<br/>') + '</td></tr>' +
                '</table>' +
                '<p style="color: #666; font-size: 13px;">Please check Salesforce Apex Jobs or contact the Salesforce Applications team.</p>' +
                '</div></div></body></html>';

            mail.setHtmlBody(html);

            List<OrgWideEmailAddress> oweaList = [
                SELECT Id FROM OrgWideEmailAddress WHERE Address = :NO_REPLY_EMAIL LIMIT 1
            ];
            if (!oweaList.isEmpty()) {
                mail.setOrgWideEmailAddressId(oweaList[0].Id);
            }

            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail }, false);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Failed to send critical exception alert: ' + e.getMessage());
        }
    }

    private static void addEmailsFromLabel(Set<String> ccSet, String labelValue) {
        if (String.isNotBlank(labelValue)) {
            for (String email : labelValue.split(',')) {
                if (String.isNotBlank(email)) {
                    ccSet.add(email.trim());
                }
            }
        }
    }
}