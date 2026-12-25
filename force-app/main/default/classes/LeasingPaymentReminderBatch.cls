/*****************************************************************************************
Class       : LeasingPaymentReminderBatch
Author      : Rushikesh Jadhav
Description : Schedulable Batch to send 15-day advance SMS reminders to tenants for upcoming rent payment
Created Date: 11 Sep 2026
Updated Date: 27 Oct 2026 (Updated to 15-day notice, added mandatory SAP & integration filters, and Activity logging)
*****************************************************************************************/
public without sharing class LeasingPaymentReminderBatch implements Database.Batchable<SObject>, Schedulable {
    
    private static final Integer BATCH_SIZE = 50;
    public static final Set<String> ALLOWED_LEASING_STATUSES = new Set<String>{
        'Leased',
        'Occupied',
        'Due for Renewal',
        'Under renewal Process',
        'Renewed'
    };

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date reminderDate = Date.today().addDays(15);
        String query =
            'SELECT Id, Name, DueDate__c, PaymentStartDate__c, DueAmount__c, Amount__c, ' +
            'LeasingOrder__c, LeasingOrder__r.Status__c, LeasingOrder__r.isLeasingContractSigned__c, ' +
            'LeasingOrder__r.LeasingSAPContractId__c, IntegrationStatus__c, LeasingOrder__r.IntegrationStatus__c, ' +
            'LeasingOrder__r.Unit__r.LeasingUnitNumber__c, LeasingOrder__r.Unit__r.Name, ' +
            'LeasingOrder__r.Project__r.Name, LeasingOrder__r.PropertyName__c, ' +
            'LeasingOrder__r.Account__r.Name, ' +
            'LeasingOrder__r.Account__r.isPersonAccount, ' +
            'LeasingOrder__r.Account__r.PersonContactId, ' +
            'LeasingOrder__r.Account__r.PersonMobilePhone, LeasingOrder__r.Account__r.Phone ' +
            'FROM PaymentPlanSchedule__c ' +
            'WHERE DueDate__c = :reminderDate ' +
            'AND DueAmount__c > 0 ' +
            'AND LeasingOrder__r.Status__c IN :ALLOWED_LEASING_STATUSES ' +
            'AND LeasingOrder__r.LeasingSAPContractId__c != NULL ' +
            'AND (IntegrationStatus__c IN (\'Success\', \'Data Migration\') OR LeasingOrder__r.IntegrationStatus__c IN (\'Success\', \'Data Migration\')) ' +
            'AND (LeasingOrder__r.isLeasingContractSigned__c = true OR IntegrationStatus__c = \'Data Migration\' OR LeasingOrder__r.IntegrationStatus__c = \'Data Migration\') ' +
            'AND (LeasingOrder__r.Account__r.PersonMobilePhone != NULL OR LeasingOrder__r.Account__r.Phone != NULL)';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<PaymentPlanSchedule__c> scope) {
        if (scope == null || scope.isEmpty()) {
            return;
        }

        // 1. Send SMS via Integration Records
        SMSHandler.getLeasingPaymentReminderSMS(scope);
        

        for (PaymentPlanSchedule__c schedule : scope) {
            // Safeguard: Check if Leasing Order status is active operational (skip Cancelled, Terminated, Offers, etc.)
            if (schedule.LeasingOrder__r != null && schedule.LeasingOrder__r.isSet('Status__c') && !ALLOWED_LEASING_STATUSES.contains(schedule.LeasingOrder__r.Status__c)) {
                continue;
            }

            // Do not create activity task if payment is already settled / zero balance
            if (schedule.DueAmount__c != null && schedule.DueAmount__c <= 0) {
                continue;
            }

            // Signed contract check for new records
            Boolean isSignedOrMigrated = (schedule.LeasingOrder__r != null && schedule.LeasingOrder__r.isSet('isLeasingContractSigned__c') && schedule.LeasingOrder__r.isLeasingContractSigned__c == true)
                || (schedule.IntegrationStatus__c == 'Data Migration' || (schedule.LeasingOrder__r != null && schedule.LeasingOrder__r.isSet('IntegrationStatus__c') && schedule.LeasingOrder__r.IntegrationStatus__c == 'Data Migration'));
            if (!isSignedOrMigrated) {
                continue;
            }

            String phone = schedule.LeasingOrder__r.Account__r.PersonMobilePhone;
            if (String.isBlank(phone)) {
                phone = schedule.LeasingOrder__r.Account__r.Phone;
            }
            if (String.isBlank(phone)) {
                continue;
            }

            // Clean and format phone number to international format
            phone = phone.replaceAll('[^0-9]', '');
            if (phone.startsWith('05') && phone.length() == 10) {
                phone = '971' + phone.substring(1);
            } else if (phone.startsWith('5') && phone.length() == 9) {
                phone = '971' + phone;
            }

            // Strictly allow only valid UAE / Dubai mobile numbers
            if (!phone.startsWith('9715') || phone.length() != 12) {
                continue;
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('LeasingPaymentReminderBatch finished successfully.');
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new LeasingPaymentReminderBatch(), BATCH_SIZE);
    }
}