/***
Class       : SMSHandler
Author      : Biswajeet
Description : 
TestClass   : SMSHandlerTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version              Date                Details
1.          V1.0              27/07/23           Initial Version 
2.          v2.0              19/01/24           updated null check and added Number in English Words. 
3.			v3.0			  22/01/24			 Added SMS Logic
4.          V4.0              15/12/2026         Refactored SMS notification logic, centralized integration
                                                 record creation, handled recipient phone numbers,
                                                 and removed unnecessary code.
****************************************************************************************************************/
public class SMSHandler {

    private static final String SUPER_APP_OTP_SMS { get { return 'Super App OTP Notification'; } }
    private static final String LEASING_PAYMENT_REMINDER_SMS { get { return 'Leasing Payment Reminder Notification'; } }
    private static final String BROKERAGE_AGREEMENT_PENDING_SIGNATURE_SMS { get { return 'Brokerage Agreement Pending Signature Notification'; } }
    private static final String RFI_SMS { get { return 'RFI Notification'; } }

/**
 * @description Prepares SMS integration records for sending Super App OTP notifications using the specified SMS template.
 * @param otpList List of OTP__c records containing OTP details.
 * @param metaData SMS template identifier used to retrieve the SMS template.
 * @return void
 */
    public static void getSuperAppOTPSMS(List<OTP__c> otpList) {
        if (otpList != null && !otpList.isEmpty()) {
            List<IntegrationRecord__c> integrationRecords = new List<IntegrationRecord__c>();
            NotificationService objNotificationService = NotificationService.getInstance();
            Map<String, SMSTemplate__c> smsTemplateMap = objNotificationService.getSMSTemplates(new Set<String>{SUPER_APP_OTP_SMS});
            for(OTP__c objOTP :otpList){
                integrationRecords.add(objNotificationService.getSMSIntegrationRecord(objOTP, smsTemplateMap.get(SUPER_APP_OTP_SMS), new List<String>{objOTP.OTPCode__c}));
            } 
            IntegrationRecordService.getInstance().insertIntegrationRecords(integrationRecords);  
        }     
    }

/**
 * @description Prepares and inserts SMS integration records for brokerage agreement pending signature reminders
 *               for agencies and their associated partners or owners using the configured SMS template.
 *              
 * @param apps List of BrokerApplication__c records requiring agreement reminders.
 * @param applicantsByApp Map of Broker Application IDs to their associated BrokerApplicant__c records.
 * @return void
 */
     public static void getAgreementReminderSMS(List<BrokerApplication__c> apps, Map<Id, List<BrokerApplicant__c>> applicantsByApp) {
        NotificationService objNotificationService = NotificationService.getInstance();
        List<IntegrationRecord__c> integrationRecords = new List<IntegrationRecord__c>();
        if (apps != null && !apps.isEmpty()) {
            Map<String, SMSTemplate__c> smsTemplateMap = objNotificationService.getSMSTemplates(new Set<String>{BROKERAGE_AGREEMENT_PENDING_SIGNATURE_SMS});
            
            for (BrokerApplication__c app : apps) {
                // =========================
                // Agency SMS
                // =========================
                List<String> templateValues = new List<String>(); 
                templateValues.add(app.ApplicationNumber__c);
                templateValues.add(app.AgreementInitiationDate__c != null ? String.valueOf(app.AgreementInitiationDate__c) : '');
                templateValues.add(app.AgreementInitiationDate__c != null ? String.valueOf(30 - app.AgreementInitiationDate__c.daysBetween(Date.today())) : '');
                
                if (String.isNotBlank(app.CompanyPhone_Number__c) && String.isNotBlank(app.CountryCode__c)) {
                    integrationRecords.add(objNotificationService.getSMSIntegrationRecord(app, smsTemplateMap.get(BROKERAGE_AGREEMENT_PENDING_SIGNATURE_SMS), templateValues));
                }
                // =========================
                // Partner / Owner SMS
                // =========================
                if (applicantsByApp != null && applicantsByApp.containsKey(app.Id)) {
                    for (BrokerApplicant__c ba : applicantsByApp.get(app.Id)) {
                        integrationRecords.add(objNotificationService.getSMSIntegrationRecord(ba, smsTemplateMap.get(BROKERAGE_AGREEMENT_PENDING_SIGNATURE_SMS), templateValues));
                    }
                }
            }
            IntegrationRecordService.getInstance().insertIntegrationRecords(integrationRecords);  
        }
    }

/**
 * @description Prepares and inserts SMS integration records for RFI reminders to broker agencies
 *               and their associated partners or owners using the configured SMS template.
 * @param rfiList List of RFI__c records requiring SMS notifications.
 * @param applicantsByApp Map of Broker Application IDs to their associated BrokerApplicant__c records.
 * @return void
 */
    public static void getRFIReminderSMS(List<RFI__c> rfiList,Map<Id, List<BrokerApplicant__c>> applicantsByApp) {
        NotificationService objNotificationService = NotificationService.getInstance();
        List<IntegrationRecord__c> integrationRecords = new List<IntegrationRecord__c>();
        Map<String, SMSTemplate__c> smsTemplateMap = objNotificationService.getSMSTemplates(new Set<String>{RFI_SMS});
        //  DEDUP SET 
        Set<String> sentNumbers = new Set<String>();

        if (rfiList != null && !rfiList.isEmpty()) {
            for (RFI__c rfi : rfiList) {
                BrokerApplication__c app = rfi.BrokerApplication__r;
                if (app != null) {  
                    List<String> templateValues = new List<String>();
                    templateValues.add(app.ApplicationNumber__c);
                    templateValues.add(Label.BAPP_BloomConnectLoginPageLink);
                    // =========================
                    // Agency SMS (DEDUPED)
                    // =========================
                    if (String.isNotBlank(app.CompanyPhone_Number__c) && String.isNotBlank(app.CountryCode__c)) {
                        String agencyNumber = '+' + app.CountryCode__c + app.CompanyPhone_Number__c;
                        if (!sentNumbers.contains(agencyNumber)) {
                        sentNumbers.add(agencyNumber);
                        }
                        integrationRecords.add(objNotificationService.getSMSIntegrationRecord(app, smsTemplateMap.get(RFI_SMS), templateValues));
                    }
            
                    // =========================
                    // Partner / Owner SMS (DEDUPED)
                    // =========================
                    if (applicantsByApp != null && applicantsByApp.containsKey(app.Id)) {
                        for (BrokerApplicant__c ba : applicantsByApp.get(app.Id)) { 
                            String applicantNumber = '+' + ba.CountryCode__c + ba.PhoneNumber__c; 
                            
                            if (sentNumbers.contains(applicantNumber)) {
                                continue; // prevent duplicate SMS
                            }
    
                            sentNumbers.add(applicantNumber);
                            integrationRecords.add(objNotificationService.getSMSIntegrationRecord(ba, smsTemplateMap.get(RFI_SMS), templateValues));   
                        }
                    }
                }
            }
        }
        IntegrationRecordService.getInstance().insertIntegrationRecords(integrationRecords);  
    }

/**
 * @description Prepares SMS integration records for eligible leasing payment reminders.
 * @param schedules List of payment plan schedules.
 * @return void
 */
    public static void getLeasingPaymentReminderSMS(List<PaymentPlanSchedule__c> schedules) {
        NotificationService objNotificationService = NotificationService.getInstance();
        List<IntegrationRecord__c> integrationRecords = new List<IntegrationRecord__c>();
        if (schedules != null && !schedules.isEmpty()) {
            Map<String, SMSTemplate__c> smsTemplateMap = objNotificationService.getSMSTemplates(new Set<String>{LEASING_PAYMENT_REMINDER_SMS});

            for (PaymentPlanSchedule__c schedule : schedules) {
                String phone = schedule.LeasingOrder__r.Account__r.PersonMobilePhone;
                if (String.isBlank(phone)) {
                    phone = schedule.LeasingOrder__r.Account__r.Phone;
                }
                if (String.isBlank(phone)) {
                    continue;
                }

                // Do not send SMS if payment is already settled / zero balance
                if (schedule.DueAmount__c != null && schedule.DueAmount__c <= 0) {
                    continue;
                }

                // Safeguard: Check if Leasing Order status is active operational (skip Cancelled, Terminated, Offers, etc.)
                if (schedule.LeasingOrder__r != null && schedule.LeasingOrder__r.isSet('Status__c') && !LeasingPaymentReminderBatch.ALLOWED_LEASING_STATUSES.contains(schedule.LeasingOrder__r.Status__c)) {
                    continue;
                }

                // Clean and format phone number to international format (e.g. 9715xxxxxxxx)
                phone = Utility.getInstance().cleanPhoneNumber(phone);
                if (phone.startsWith('05') && phone.length() == 10) {
                    phone = '971' + phone.substring(1);
                } else if (phone.startsWith('5') && phone.length() == 9) {
                    phone = '971' + phone;
                }

                // Strictly allow only valid UAE / Dubai mobile numbers (must start with 9715 and be exactly 12 digits)
                if (!phone.startsWith('9715') || phone.length() != 12) {
                    continue;
                }

                List<String> leasingPaymentReminderSMSValues = prepareLeasingPaymentReminderSMSValues(schedule);
                schedule.LeasingOrder__r.Account__r.PersonMobilePhone = phone;
                integrationRecords.add(objNotificationService.getSMSIntegrationRecord(schedule, smsTemplateMap.get(LEASING_PAYMENT_REMINDER_SMS), leasingPaymentReminderSMSValues));
            }
            IntegrationRecordService.getInstance().insertIntegrationRecords(integrationRecords); 
        }
    }

/**
 * @description Prepares SMS template values for leasing payment reminders.
 * @param schedule Payment plan schedule record.
 * @return List<String> containing amount, unit number, project name and due date.
 */
    public static List<String> prepareLeasingPaymentReminderSMSValues(PaymentPlanSchedule__c schedule) {
        List<String> leasingPaymentReminderSMSValues = new List<String>();
        // Amount
        Decimal amountVal = schedule.DueAmount__c != null && schedule.DueAmount__c > 0 
            ? schedule.DueAmount__c 
            : (schedule.Amount__c != null ? schedule.Amount__c : 0);
        String formattedAmount = 'AED ' + amountVal.setScale(2).format();

        // Unit Number
        String unitNumber = schedule.LeasingOrder__r.Unit__r.LeasingUnitNumber__c != null 
            ? schedule.LeasingOrder__r.Unit__r.LeasingUnitNumber__c 
            : (schedule.LeasingOrder__r.Unit__r.Name != null ? schedule.LeasingOrder__r.Unit__r.Name : '');

        // Project Name
        String projectName = schedule.LeasingOrder__r.Project__r.Name != null 
            ? schedule.LeasingOrder__r.Project__r.Name 
            : (schedule.LeasingOrder__r.PropertyName__c != null ? schedule.LeasingOrder__r.PropertyName__c : '');

        // Due Date (e.g. 16 September 2026)
        Date dueDate = schedule.DueDate__c != null ? schedule.DueDate__c : schedule.PaymentStartDate__c;
        String formattedDate = '';
        if (dueDate != null) {
            formattedDate = DateTime.newInstance(dueDate.year(), dueDate.month(), dueDate.day()).format('dd MMMM yyyy');
        }

        leasingPaymentReminderSMSValues.add(formattedAmount);
        leasingPaymentReminderSMSValues.add(unitNumber);
        leasingPaymentReminderSMSValues.add(projectName);
        leasingPaymentReminderSMSValues.add(formattedDate);

        return leasingPaymentReminderSMSValues;
    }
}