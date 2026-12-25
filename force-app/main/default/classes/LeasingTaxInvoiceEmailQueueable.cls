/***
Class       : LeasingTaxInvoiceEmailQueueable
Author      : Rushikesh Jadhav
Description : Queueable job to render Tax Invoice PDFs and email them to Tenants
              for Retail and Commercial properties.
              Delegates all queries and DML to service classes as per Bloom architecture.
TestClass   : LeasingTaxInvoiceNotificationTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version    Date          Details
1.      V1.0       23/09/2026    Initial Version (Phase 1 Automated Tax Invoice Email)
2.      V1.1       29/09/2026    Included Residential property usage as per business requirement
3.      V1.2       01/10/2026    Refactored to Bloom Queueable pattern (zero SOQL/DML, uses EmailService & Service classes)
4.      V1.3       06/10/2026    Updated recipient routing to send directly to Tenant with Commercial CC
5.      V1.4       04/11/2026    Added Activity Task creation under Leasing Order
6.      V1.5       09/11/2026    Segregated CC routing: Residential uses ResidentialTaxInvoiceCC (Finance + Kannan) + Leasing Order Owner, excluding Retail Leasing staff.
7.      V1.6       26/11/2026    Integrated Daily Monitoring & Failure Notification Alert to Kannan & Mohanakannan, capturing missing customer emails, pending RefDoc, and runtime errors.
****************************************************************************************************************/
public without sharing class LeasingTaxInvoiceEmailQueueable implements Queueable, Database.AllowsCallouts {

    private Set<Id> scheduleIds;
    private Set<Id> otherChargeIds;
    private Set<Id> missingRefDocScheduleIds;
    private Set<Id> missingRefDocChargeIds;

    public LeasingTaxInvoiceEmailQueueable(Set<Id> scheduleIds, Set<Id> otherChargeIds) {
        this(scheduleIds, otherChargeIds, new Set<Id>(), new Set<Id>());
    }

    public LeasingTaxInvoiceEmailQueueable(Set<Id> scheduleIds, Set<Id> otherChargeIds, Set<Id> missingRefDocScheduleIds, Set<Id> missingRefDocChargeIds) {
        this.scheduleIds = scheduleIds != null ? scheduleIds : new Set<Id>();
        this.otherChargeIds = otherChargeIds != null ? otherChargeIds : new Set<Id>();
        this.missingRefDocScheduleIds = missingRefDocScheduleIds != null ? missingRefDocScheduleIds : new Set<Id>();
        this.missingRefDocChargeIds = missingRefDocChargeIds != null ? missingRefDocChargeIds : new Set<Id>();
    }

    public void execute(QueueableContext qc) {
        if (this.scheduleIds.isEmpty() && this.otherChargeIds.isEmpty() &&
            this.missingRefDocScheduleIds.isEmpty() && this.missingRefDocChargeIds.isEmpty()) {
            return;
        }

        LeasingTaxInvoiceNotificationService.TaxInvoiceSummaryReport report = 
            new LeasingTaxInvoiceNotificationService.TaxInvoiceSummaryReport();
        report.reportDate = Date.today();
        report.totalDueSchedules = this.scheduleIds.size() + this.missingRefDocScheduleIds.size();
        report.totalDueCharges = this.otherChargeIds.size() + this.missingRefDocChargeIds.size();

        try {
            // Process schedules missing SAP RefDoc on Due Date
            if (!this.missingRefDocScheduleIds.isEmpty()) {
                List<PaymentPlanSchedule__c> missingSchedules = 
                    LeasingTaxInvoiceNotificationService.getInstance().getSchedulesForMonitoring(this.missingRefDocScheduleIds);
                for (PaymentPlanSchedule__c pps : missingSchedules) {
                    report.addFailedItem(
                        pps.Id,
                        pps.Name,
                        pps.LeasingOrder__c,
                        pps.LeasingOrder__r?.Name,
                        pps.LeasingOrder__r?.Account__r?.Name,
                        pps.RefDocno__c,
                        'Rent Installment',
                        'SAP Invoice Number (RefDoc) Pending on Due Date'
                    );
                }
            }

            // Process other charges missing SAP RefDoc on Due Date
            if (!this.missingRefDocChargeIds.isEmpty()) {
                List<LeasingOrdersOtherCharges__c> missingCharges = 
                    LeasingTaxInvoiceNotificationService.getInstance().getOtherChargesForMonitoring(this.missingRefDocChargeIds);
                for (LeasingOrdersOtherCharges__c oc : missingCharges) {
                    report.addFailedItem(
                        oc.Id,
                        oc.Name,
                        oc.LeasingOrder__c,
                        oc.LeasingOrder__r?.Name,
                        oc.LeasingOrder__r?.Account__r?.Name,
                        oc.RefDocno__c,
                        'Other Charge',
                        'SAP Invoice Number (RefDoc) Pending on Due Date'
                    );
                }
            }

            // 1. Fetch Org-Wide Email Address via EmailService (Bloom Standard Pattern)
            Id oweaId;
            try {
                OrgWideEmailAddress owea = EmailService.getInstance().getOrgWideEmailAddressByDisplayName(Constants.BLOOM_NO_REPLY_LABEL);
                if (owea != null) {
                    oweaId = owea.Id;
                }
            } catch (Exception ex) {
                // Fallback if OWEA is not configured or in test context
            }

            // 2. Fetch Commercial and Residential CC Addresses
            List<String> commercialCCAddresses = new List<String>();
            String commercialCC = Label.CommercialLeaseCCAddress;
            if (String.isNotBlank(commercialCC)) {
                for (String email : commercialCC.split(',')) {
                    if (String.isNotBlank(email)) {
                        commercialCCAddresses.add(email.trim());
                    }
                }
            }

            List<String> residentialCCAddresses = new List<String>();
            String residentialCC = Label.ResidentialTaxInvoiceCC;
            if (String.isNotBlank(residentialCC)) {
                for (String email : residentialCC.split(',')) {
                    if (String.isNotBlank(email)) {
                        residentialCCAddresses.add(email.trim());
                    }
                }
            }

            // 3. Contact Email for HTML template
            String contactEmail = Label.TaxInvoiceContactEmail;
            if (String.isBlank(contactEmail)) {
                contactEmail = 'mkandy@bloomholding.com';
            }

            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
            List<PaymentPlanSchedule__c> schedulesToUpdate = new List<PaymentPlanSchedule__c>();
            List<LeasingOrdersOtherCharges__c> chargesToUpdate = new List<LeasingOrdersOtherCharges__c>();
            List<Task> activityTasksToInsert = new List<Task>();

            // Query records via Service Class
            List<PaymentPlanSchedule__c> schedules = !this.scheduleIds.isEmpty()
                ? LeasingTaxInvoiceNotificationService.getInstance().getSchedulesForTaxInvoice(this.scheduleIds)
                : new List<PaymentPlanSchedule__c>();

            List<LeasingOrdersOtherCharges__c> charges = !this.otherChargeIds.isEmpty()
                ? LeasingTaxInvoiceNotificationService.getInstance().getOtherChargesForTaxInvoice(this.otherChargeIds)
                : new List<LeasingOrdersOtherCharges__c>();

            // 4. Gather Corporate Account IDs and Person Contact IDs
            Set<Id> corporateAccountIds = new Set<Id>();
            Set<Id> personContactIds = new Set<Id>();
            for (PaymentPlanSchedule__c pps : schedules) {
                if (pps.LeasingOrder__r?.Account__c != null && pps.LeasingOrder__r.Account__r.IsPersonAccount != true) {
                    corporateAccountIds.add(pps.LeasingOrder__r.Account__c);
                } else if (pps.LeasingOrder__r?.Account__r?.IsPersonAccount == true && pps.LeasingOrder__r.Account__r.PersonContactId != null) {
                    personContactIds.add(pps.LeasingOrder__r.Account__r.PersonContactId);
                }
            }
            for (LeasingOrdersOtherCharges__c oc : charges) {
                if (oc.LeasingOrder__r?.Account__c != null && oc.LeasingOrder__r.Account__r.IsPersonAccount != true) {
                    corporateAccountIds.add(oc.LeasingOrder__r.Account__c);
                } else if (oc.LeasingOrder__r?.Account__r?.IsPersonAccount == true && oc.LeasingOrder__r.Account__r.PersonContactId != null) {
                    personContactIds.add(oc.LeasingOrder__r.Account__r.PersonContactId);
                }
            }

            Map<Id, String> corporateEmailByAccountId = new Map<Id, String>();
            if (!corporateAccountIds.isEmpty()) {
                for (Contact c : [
                    SELECT Id, Email, AccountId, PrimaryContact__c
                    FROM Contact
                    WHERE AccountId IN :corporateAccountIds
                    AND Email != null
                    ORDER BY PrimaryContact__c DESC, CreatedDate ASC
                ]) {
                    if (!corporateEmailByAccountId.containsKey(c.AccountId)) {
                        corporateEmailByAccountId.put(c.AccountId, c.Email);
                    }
                }
            }

            Map<Id, String> personEmailByContactId = new Map<Id, String>();
            if (!personContactIds.isEmpty()) {
                for (Contact c : [
                    SELECT Id, Email
                    FROM Contact
                    WHERE Id IN :personContactIds
                    AND Email != null
                ]) {
                    personEmailByContactId.put(c.Id, c.Email);
                }
            }

            // 5. Process Payment Plan Schedules
            for (PaymentPlanSchedule__c pps : schedules) {
                try {
                    String tenantEmail;
                    if (pps.LeasingOrder__r?.Account__r?.IsPersonAccount == true) {
                        tenantEmail = personEmailByContactId.get(pps.LeasingOrder__r.Account__r.PersonContactId);
                        if (String.isBlank(tenantEmail) && String.isNotBlank(pps.LeasingOrder__r?.Account__r?.Email__c)) {
                            tenantEmail = pps.LeasingOrder__r.Account__r.Email__c;
                        }
                    } else if (pps.LeasingOrder__r?.Account__c != null) {
                        tenantEmail = corporateEmailByAccountId.get(pps.LeasingOrder__r.Account__c);
                        if (String.isBlank(tenantEmail) && String.isNotBlank(pps.LeasingOrder__r?.Account__r?.CompanyEmail__c)) {
                            tenantEmail = pps.LeasingOrder__r.Account__r.CompanyEmail__c;
                        }
                        if (String.isBlank(tenantEmail) && String.isNotBlank(pps.LeasingOrder__r?.Account__r?.Email__c)) {
                            tenantEmail = pps.LeasingOrder__r.Account__r.Email__c;
                        }
                    }

                    if (String.isBlank(tenantEmail)) {
                        System.debug(LoggingLevel.WARN, 'Tenant email not found for schedule: ' + pps.Id);
                        report.addFailedItem(
                            pps.Id,
                            pps.Name,
                            pps.LeasingOrder__c,
                            pps.LeasingOrder__r?.Name,
                            pps.LeasingOrder__r?.Account__r?.Name,
                            pps.RefDocno__c,
                            'Rent Installment',
                            'Customer Email Missing on Account / Primary Contact'
                        );
                        continue;
                    }

                    PageReference pdfPage = Page.PaymentPlanTaxInvoicePDF;
                    pdfPage.getParameters().put('id', pps.Id);
                    Blob pdfBlob;
                    if (!Test.isRunningTest()) {
                        pdfBlob = pdfPage.getContentAsPDF();
                    } else {
                        pdfBlob = Blob.valueOf('Mock Tax Invoice PDF for Payment Plan');
                    }

                    String invoiceNo = pps.RefDocno__c;
                    String customerName = pps.LeasingOrder__r?.Account__r?.Name != null ? pps.LeasingOrder__r.Account__r.Name : 'Customer';
                    String companyName = String.isNotBlank(pps.LeasingOrder__r?.Project__r?.Leasing_Company__r?.Name) 
                        ? pps.LeasingOrder__r.Project__r.Leasing_Company__r.Name 
                        : 'Bloom Holding';

                    Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                    attachment.setContentType('application/pdf');
                    attachment.setFileName('Tax_Invoice_' + invoiceNo.replaceAll('[^a-zA-Z0-9-_]', '_') + '.pdf');
                    attachment.setBody(pdfBlob);

                    String usage = pps.LeasingOrder__r?.PropertyUsage__c;
                    List<String> emailCCList = new List<String>();
                    if (usage == 'Residential') {
                        emailCCList.addAll(residentialCCAddresses);
                        String ownerEmail = pps.LeasingOrder__r?.Owner?.Email;
                        if (String.isNotBlank(ownerEmail) && !emailCCList.contains(ownerEmail.trim())) {
                            emailCCList.add(ownerEmail.trim());
                        }
                    } else {
                        emailCCList.addAll(commercialCCAddresses);
                    }

                    Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                    mail.setToAddresses(new List<String>{ tenantEmail.trim() });
                    if (!emailCCList.isEmpty()) {
                        mail.setCcAddresses(emailCCList);
                    }
                    mail.setSubject('Tax Invoice - ' + invoiceNo + ' - ' + customerName);
                    if (oweaId != null) {
                        mail.setOrgWideEmailAddressId(oweaId);
                    }

                    String htmlBody = buildHtmlEmailBody(companyName, contactEmail);
                    mail.setHtmlBody(htmlBody);
                    mail.setFileAttachments(new List<Messaging.EmailFileAttachment>{ attachment });

                    emailsToSend.add(mail);
                    schedulesToUpdate.add(new PaymentPlanSchedule__c(
                        Id = pps.Id,
                        IsTaxInvoiceSent__c = true
                    ));

                    report.totalSentSchedules = (report.totalSentSchedules != null ? report.totalSentSchedules : 0) + 1;

                    if (pps.LeasingOrder__c != null) {
                        String taskSubject = 'Email: Tax Invoice - ' + invoiceNo + ' - ' + customerName;
                        String taskDesc = 'Tax Invoice ' + invoiceNo + ' has been emailed to tenant: ' + tenantEmail.trim();
                        Id contactId = (pps.LeasingOrder__r?.Account__r?.IsPersonAccount == true) 
                            ? pps.LeasingOrder__r.Account__r.PersonContactId 
                            : null;
                        activityTasksToInsert.add(new Task(
                            WhatId = pps.LeasingOrder__c,
                            WhoId = contactId,
                            Subject = taskSubject.abbreviate(255),
                            Description = taskDesc,
                            Status = 'Completed',
                            Priority = 'Normal',
                            ActivityDate = Date.today(),
                            TaskSubtype = 'Email'
                        ));
                    }
                } catch (Exception ex) {
                    ErrorLogHandler.logError('LeasingTaxInvoiceEmailQueueable', 'processSchedule:' + pps.Id, ex, '');
                    report.addFailedItem(
                        pps.Id,
                        pps.Name,
                        pps.LeasingOrder__c,
                        pps.LeasingOrder__r?.Name,
                        pps.LeasingOrder__r?.Account__r?.Name,
                        pps.RefDocno__c,
                        'Rent Installment',
                        'PDF Generation / System Error: ' + ex.getMessage().abbreviate(120)
                    );
                }
            }

            // 6. Process Other Charges
            for (LeasingOrdersOtherCharges__c oc : charges) {
                try {
                    String tenantEmail;
                    if (oc.LeasingOrder__r?.Account__r?.IsPersonAccount == true) {
                        tenantEmail = personEmailByContactId.get(oc.LeasingOrder__r.Account__r.PersonContactId);
                        if (String.isBlank(tenantEmail) && String.isNotBlank(oc.LeasingOrder__r?.Account__r?.Email__c)) {
                            tenantEmail = oc.LeasingOrder__r.Account__r.Email__c;
                        }
                    } else if (oc.LeasingOrder__r?.Account__c != null) {
                        tenantEmail = corporateEmailByAccountId.get(oc.LeasingOrder__r.Account__c);
                        if (String.isBlank(tenantEmail) && String.isNotBlank(oc.LeasingOrder__r?.Account__r?.CompanyEmail__c)) {
                            tenantEmail = oc.LeasingOrder__r.Account__r.CompanyEmail__c;
                        }
                        if (String.isBlank(tenantEmail) && String.isNotBlank(oc.LeasingOrder__r?.Account__r?.Email__c)) {
                            tenantEmail = oc.LeasingOrder__r.Account__r.Email__c;
                        }
                    }

                    if (String.isBlank(tenantEmail)) {
                        System.debug(LoggingLevel.WARN, 'Tenant email not found for other charge: ' + oc.Id);
                        report.addFailedItem(
                            oc.Id,
                            oc.Name,
                            oc.LeasingOrder__c,
                            oc.LeasingOrder__r?.Name,
                            oc.LeasingOrder__r?.Account__r?.Name,
                            oc.RefDocno__c,
                            'Other Charge',
                            'Customer Email Missing on Account / Primary Contact'
                        );
                        continue;
                    }

                    PageReference pdfPage = Page.LeasingOtherChargeTaxInvoice;
                    pdfPage.getParameters().put('id', oc.Id);
                    Blob pdfBlob;
                    if (!Test.isRunningTest()) {
                        pdfBlob = pdfPage.getContentAsPDF();
                    } else {
                        pdfBlob = Blob.valueOf('Mock Tax Invoice PDF for Other Charge');
                    }

                    String invoiceNo = oc.RefDocno__c;
                    String customerName = oc.LeasingOrder__r?.Account__r?.Name != null ? oc.LeasingOrder__r.Account__r.Name : 'Customer';
                    String companyName = String.isNotBlank(oc.LeasingOrder__r?.Project__r?.Leasing_Company__r?.Name) 
                        ? oc.LeasingOrder__r.Project__r.Leasing_Company__r.Name 
                        : 'Bloom Holding';

                    Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                    attachment.setContentType('application/pdf');
                    attachment.setFileName('Tax_Invoice_' + invoiceNo.replaceAll('[^a-zA-Z0-9-_]', '_') + '.pdf');
                    attachment.setBody(pdfBlob);

                    String usage = oc.LeasingOrder__r?.PropertyUsage__c;
                    List<String> emailCCList = new List<String>();
                    if (usage == 'Residential') {
                        emailCCList.addAll(residentialCCAddresses);
                        String ownerEmail = oc.LeasingOrder__r?.Owner?.Email;
                        if (String.isNotBlank(ownerEmail) && !emailCCList.contains(ownerEmail.trim())) {
                            emailCCList.add(ownerEmail.trim());
                        }
                    } else {
                        emailCCList.addAll(commercialCCAddresses);
                    }

                    Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                    mail.setToAddresses(new List<String>{ tenantEmail.trim() });
                    if (!emailCCList.isEmpty()) {
                        mail.setCcAddresses(emailCCList);
                    }
                    mail.setSubject('Tax Invoice - ' + invoiceNo + ' - ' + customerName);
                    if (oweaId != null) {
                        mail.setOrgWideEmailAddressId(oweaId);
                    }

                    String htmlBody = buildHtmlEmailBody(companyName, contactEmail);
                    mail.setHtmlBody(htmlBody);
                    mail.setFileAttachments(new List<Messaging.EmailFileAttachment>{ attachment });

                    emailsToSend.add(mail);
                    chargesToUpdate.add(new LeasingOrdersOtherCharges__c(
                        Id = oc.Id,
                        IsTaxInvoiceSent__c = true
                    ));

                    report.totalSentCharges = (report.totalSentCharges != null ? report.totalSentCharges : 0) + 1;

                    if (oc.LeasingOrder__c != null) {
                        String taskSubject = 'Email: Tax Invoice - ' + invoiceNo + ' - ' + customerName;
                        String taskDesc = 'Tax Invoice ' + invoiceNo + ' has been emailed to tenant: ' + tenantEmail.trim();
                        Id contactId = (oc.LeasingOrder__r?.Account__r?.IsPersonAccount == true) 
                            ? oc.LeasingOrder__r.Account__r.PersonContactId 
                            : null;
                        activityTasksToInsert.add(new Task(
                            WhatId = oc.LeasingOrder__c,
                            WhoId = contactId,
                            Subject = taskSubject.abbreviate(255),
                            Description = taskDesc,
                            Status = 'Completed',
                            Priority = 'Normal',
                            ActivityDate = Date.today(),
                            TaskSubtype = 'Email'
                        ));
                    }
                } catch (Exception ex) {
                    ErrorLogHandler.logError('LeasingTaxInvoiceEmailQueueable', 'processOtherCharge:' + oc.Id, ex, '');
                    report.addFailedItem(
                        oc.Id,
                        oc.Name,
                        oc.LeasingOrder__c,
                        oc.LeasingOrder__r?.Name,
                        oc.LeasingOrder__r?.Account__r?.Name,
                        oc.RefDocno__c,
                        'Other Charge',
                        'PDF Generation / System Error: ' + ex.getMessage().abbreviate(120)
                    );
                }
            }

            // 7. Send Customer Emails via EmailService
            if (!emailsToSend.isEmpty()) {
                EmailService.getInstance().sendEmail(emailsToSend);
            }

            // 8. Update Sent Flags via Service Layer
            if (!schedulesToUpdate.isEmpty()) {
                LeasingPaymentScheduleService.getInstance().updatePaymentPlanSchedules(schedulesToUpdate);
            }
            if (!chargesToUpdate.isEmpty()) {
                LeasingOtherChargesService.getInstance().updateLeasingOtherCharges(chargesToUpdate);
            }

            // 9. Insert Activity Tasks under Leasing Order
            if (!activityTasksToInsert.isEmpty()) {
                Database.insert(activityTasksToInsert, false);
            }

            // Summary email is dispatched once daily by LeasingTaxInvoiceSummaryScheduler (morning 8-9 AM).

        } catch (Exception ex) {
            ErrorLogHandler.logError('LeasingTaxInvoiceEmailQueueable', 'execute', ex, '');
        }
    }

    private static String buildHtmlEmailBody(String companyName, String contactEmail) {
        String displayCompany = String.isNotBlank(companyName) ? companyName : 'Bloom Holding';
        String emailToContact = String.isNotBlank(contactEmail) ? contactEmail : 'mkandy@bloomholding.com';

        return '<html>' +
            '<head>' +
            '<title>Tax Invoice</title>' +
            '<style type="text/css"><!--' +
            'p { margin: 10px 0; padding: 0; }' +
            'table { border-collapse: collapse; }' +
            'body, #bodyTable, #bodyCell { height: 100%; margin: 0; padding: 0; width: 100%; }' +
            '.templateContainer { max-width: 600px !important; width: 100%; }' +
            '-->' +
            '</style>' +
            '</head>' +
            '<body style="height: auto; min-height: auto; margin: 0; padding: 0; background-color: #ffffff;">' +
            '<center>' +
            '<table align="center" border="0" cellpadding="0" cellspacing="0" height="100%" id="bodyTable" width="100%" style="background-color: #ffffff; padding: 20px 0;">' +
            '<tr>' +
            '<td align="center" id="bodyCell" valign="top" style="background-color: #ffffff;">' +
            '<table border="0" cellpadding="0" cellspacing="0" class="templateContainer" width="100%" style="max-width: 600px; width: 100%; background-color: #f8f5eb; border-collapse: collapse; margin: 0 auto;">' +
            '<!-- BLOOM COMMON HEADER IMAGE -->' +
            '<tr>' +
            '<td align="center" style="padding: 0; margin: 0; line-height: 0; font-size: 0; background-color: #f8f5eb;">' +
            '<img alt="we Bloom together" src="https://mcusercontent.com/d2d86b9913f82f72fbb9898b1/images/53373d81-d148-7a75-13e6-cf52989d9639.png" style="max-width: 600px; width: 100%; display: block; margin: 0 auto; height: auto; border: 0;" title="we Bloom together" />' +
            '</td>' +
            '</tr>' +
            '<!-- BODY CONTENT -->' +
            '<tr>' +
            '<td align="left" style="background-color: #f8f5eb; padding: 24px 30px; font-family: Helvetica, Arial, sans-serif; font-size: 15px; line-height: 160%; color: #333333; text-align: left;">' +
            '<p style="margin: 0 0 16px 0; font-size: 15px; color: #333333;">Dear Customer,</p>' +
            '<p style="margin: 0 0 16px 0; font-size: 15px; color: #333333;">Please find attached your tax invoice.</p>' +
            '<p style="margin: 0 0 16px 0; font-size: 15px; color: #333333;">The method of payment and bank details are provided in the attached tax invoice.</p>' +
            '<p style="margin: 0 0 16px 0; font-size: 15px; color: #333333;">We look forward to receiving your payment promptly and thank you in advance on behalf of the company.</p>' +
            '<p style="margin: 0 0 16px 0; font-size: 15px; color: #333333;">If the payment has already been made, kindly retain this invoice for your reference.</p>' +
            '<p style="margin: 0 0 20px 0; font-size: 15px; color: #333333;">Should you require any further details, please contact us at <a href="mailto:' + emailToContact + '" style="color: #007C89; text-decoration: underline;">' + emailToContact + '</a>.</p>' +
            '<p style="margin: 0 0 20px 0; font-size: 14px; color: #555555; line-height: 150%;"><strong>Note:</strong> This is an auto-generated email. Kindly do not reply to this email. All queries should be addressed to the email addresses mentioned above.</p>' +
            '<p style="margin: 20px 0 0 0; font-size: 15px; color: #333333; line-height: 150%;">' +
            'Regards,<br/>' +
            '<strong>' + displayCompany + '</strong>' +
            '</p>' +
            '</td>' +
            '</tr>' +
            '<!-- BCM FOOTER BANNER IMAGE -->' +
            '<tr>' +
            '<td align="center" style="padding: 0; margin: 0; line-height: 0; font-size: 0; background-color: #f8f5eb;">' +
            '<img alt="Bloom Curated Community Living" src="https://mcusercontent.com/d2d86b9913f82f72fbb9898b1/images/c376d512-75ca-2197-3aed-959794152e0e.png" style="max-width: 600px; width: 100%; display: block; margin: 0 auto; height: auto; border: 0;" title="Bloom Footer" />' +
            '</td>' +
            '</tr>' +
            '</table>' +
            '</td>' +
            '</tr>' +
            '</table>' +
            '</center>' +
            '</body>' +
            '</html>';
    }
}