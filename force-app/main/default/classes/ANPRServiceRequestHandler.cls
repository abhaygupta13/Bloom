/*****************************************************************************************
Class       : ANPRServiceRequestHandler
Author      : Aman Bharti
Description : 
test Class  : ANPRServiceRequestHandlerTest 
Created Date: 18 DEC 2026
*****************************************************************************************/
public inherited sharing class ANPRServiceRequestHandler {

    private static ANPRServiceRequestHandler instance;
    private static final String BLOOM_NO_REPLY_SALES_OW_EMAIL_ID = 'BloomNoReplySalesOWEmailId';
    private static final String VEHICLE_REGISTRATION_URL = 'VehicleRegistrationURL';
    private static final String VEHICLE_REGISTRATION_EMAIL_ID = 'VehicleRegistrationEmailTempId';

    public class ANPREmailException extends Exception {}

    private ANPRServiceRequestHandler() {

    }

    public static ANPRServiceRequestHandler getInstance() {
        if(instance == null) {
            instance = new ANPRServiceRequestHandler();
        }
        return instance;
    }

      /**
 * @description Sends ANPR vehicle registration emails to Residents.
 * @param accountIds Set of Account IDs for which registration emails are to be sent.
 */

    public void sendEmailToResidents(Set<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) {
            return;
        }

        EmailService objEmailService = EmailService.getInstance();
        MetadataService objMetadataService = MetadataService.getInstance();
        Id noReplyBloomSalesOWDId = objMetadataService.getAppSettingTextValue(BLOOM_NO_REPLY_SALES_OW_EMAIL_ID);
        Id vehicleRegistrationEmailId = objMetadataService.getAppSettingTextValue(VEHICLE_REGISTRATION_EMAIL_ID);
        String baseURL = objMetadataService.getAppSettingTextValue(VEHICLE_REGISTRATION_URL);

        EmailTemplate vehicleRegistrationET = objEmailService.getEmailTemplateById(vehicleRegistrationEmailId);
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        for (Account acc : AccountService.getInstance().getAccountsWithPrimrayContact(accountIds)) {
            Id recipientId = acc.IsPersonAccount ? acc.PersonContactId : (acc.Contacts.isEmpty() ? null : acc.Contacts[0].Id);
            if (recipientId == null) {
                continue;
            }
            String registrationLink = baseURL + acc.Id;
            String emailBody = vehicleRegistrationET.HtmlValue
                .replace('[LinkEnglish]', '<a href="' + registrationLink + '">Click here to register.</a>')
                .replace('[LinkArabic]', '<a href="' + registrationLink + '">اضغط هنا للتسجيل.</a>');
            emails.add(objEmailService.getSingleEmailMessage(null, acc.Id, recipientId, vehicleRegistrationET.Subject, emailBody, noReplyBloomSalesOWDId));
        }

        if (emails.isEmpty()) {
            throw new ANPREmailException('No primary contact found for the Resident\'s Account.');
        }

        List<Messaging.SendEmailResult> results = objEmailService.sendEmail(emails);
        if (results == null) {
            throw new ANPREmailException('The email could not be sent. Please check the email configuration and try again.');
        }

        List<String> errors = new List<String>();
        for (Messaging.SendEmailResult result : results) {
            for (Messaging.SendEmailError err : result.getErrors()) {
                errors.add(err.getMessage());
            }
        }
        if (!errors.isEmpty()) {
            throw new ANPREmailException('The email could not be sent: ' + String.join(errors, '; '));
        }
    }
}