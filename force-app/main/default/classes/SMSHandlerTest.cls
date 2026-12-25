@IsTest
public class SMSHandlerTest {

    private static final String SMS_SENDER = 'Bloom Cares';

    @TestSetup
    static void setupTestData() {

        List<SMSTemplate__c> smsTemplates = new List<SMSTemplate__c>{

        TestDataFactory.createSMSTemplate('Super App OTP Notification', SMS_SENDER, 'Your OTP is {0}'),
        TestDataFactory.createSMSTemplate('Brokerage Agreement Pending Signature Notification', SMS_SENDER, 'Application {0}, initiation date {1}, days remaining {2}'),
        TestDataFactory.createSMSTemplate('RFI Notification', SMS_SENDER, 'Application {0}, login {1}'),
        TestDataFactory.createSMSTemplate('Leasing Payment Reminder Notification', SMS_SENDER, 'Dear Valued Tenant, {0}, unit {1}, project {2}, due {3}')
        };
        insert smsTemplates;

        Id personAccountRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();

       Account acc = new Account(
        RecordTypeId = personAccountRecordTypeId,
        LastName = 'Test Tenant',
        PersonMobilePhone = '0501234567',
        PersonMailingStreet = 'Test Street',
        PersonMailingCity = 'Abu Dhabi',
        PersonMailingState = 'Abu Dhabi',
        PersonMailingPostalCode = '00000',
        PersonMailingCountry = 'United Arab Emirates'
        );
        insert acc;

        Company__c company = new Company__c(Name = 'Test Company');
        insert company;

        Project__c project = new Project__c(Name = 'Bloom Central', Leasing_Company__c = company.Id);
        insert project;

        Unit__c unit = new Unit__c(Name = 'MK-0410', LeasingUnitNumber__c = 'MK-0410', SAP_Unit_Number__c = 'SAP12345', Project__c = project.Id);
        insert unit;

        LeasingOrder__c leasingOrder = new LeasingOrder__c(Name = 'LO-TEST-001', Account__c = acc.Id, Project__c = project.Id, Unit__c = unit.Id, Status__c = 'Leased');
        insert leasingOrder;

        leasingOrder.Status__c = 'Leased';
        update leasingOrder;

        PaymentPlanSchedule__c schedule = TestDataFactory.createLeasingScheduleForSMS(leasingOrder.Id);
        insert schedule;
    }

    @IsTest
    static void testGetSuperAppOTPSMS() {

        OTP__c otp = TestDataFactory.createOTP(5, 'SMS', 'Bloom App Registration', null, null, '123456', false, null);
        otp.PhoneNumber__c = '971501234567';

        Test.startTest();
        insert otp;
        Test.stopTest();

        List<IntegrationRecord__c> integrationRecords = [SELECT Id, RecordId__c, Param1__c, Param2__c, LongTextParam1__c FROM IntegrationRecord__c
            WHERE RecordId__c = :otp.Id AND Type__c = 'SMS_NOTIFICATION_INTEGRATION'];

        System.assertEquals(1, integrationRecords.size());
        System.assertEquals(SMS_SENDER, integrationRecords[0].Param1__c);
        System.assertEquals('971501234567', integrationRecords[0].Param2__c);
        System.assertEquals('Your OTP is 123456', integrationRecords[0].LongTextParam1__c);
    }

    @IsTest
    static void testAgreementReminderSMS() {

        BrokerApplication__c app = TestDataFactory.createBrokerApplication('Agreement Test Application', null);

        app = [SELECT Id, ApplicationNumber__c, AgreementInitiationDate__c, CompanyPhone_Number__c, CountryCode__c
            FROM BrokerApplication__c WHERE Id = :app.Id];

        app.CompanyPhone_Number__c = '501234568';
        app.CountryCode__c = '971';
        app.AgreementInitiationDate__c = Date.today().addDays(-5);

        BrokerApplicant__c applicant = TestDataFactory.createBrokerApplicant(app.Id);

        applicant.BrokerContactRole__c = 'Partner';
        applicant.PhoneNumber__c = '501234569';
        applicant.CountryCode__c = '971';

        Map<Id, List<BrokerApplicant__c>> applicantsByApp = new Map<Id, List<BrokerApplicant__c>>{
            app.Id => new List<BrokerApplicant__c>{applicant}
        };

        Test.startTest();
        SMSHandler.getAgreementReminderSMS(new List<BrokerApplication__c>{app}, applicantsByApp);
        Test.stopTest();

        List<IntegrationRecord__c> integrationRecords = [SELECT Id, RecordId__c, Param1__c, Param2__c, LongTextParam1__c FROM IntegrationRecord__c 
        WHERE RecordId__c IN :new Set<Id>{app.Id, applicant.Id} AND Type__c = 'SMS_NOTIFICATION_INTEGRATION'];

        System.assertEquals(2, integrationRecords.size(), 'Two SMS integration records should be created.');

        String expectedMessage = 'Application ' + app.ApplicationNumber__c +', initiation date ' + String.valueOf(app.AgreementInitiationDate__c) +', days remaining 25';

        for (IntegrationRecord__c record : integrationRecords) {

            System.assertEquals(SMS_SENDER, record.Param1__c);
            System.assertEquals(expectedMessage, record.LongTextParam1__c);

            if (record.RecordId__c == app.Id) {
                System.assertEquals('971501234568', record.Param2__c);
            } else {
                System.assertEquals('971501234569', record.Param2__c);
            }
        }
    }

    @IsTest
    static void testRFIReminderSMS() {

        BrokerApplication__c app = TestDataFactory.createBrokerApplication('RFI Test Application', null);

        app = [SELECT Id, ApplicationNumber__c, CompanyPhone_Number__c, CountryCode__c
            FROM BrokerApplication__c WHERE Id = :app.Id];

        app.CompanyPhone_Number__c = '501234568';
        app.CountryCode__c = '971';

        BrokerApplicant__c applicant = TestDataFactory.createBrokerApplicant(app.Id);

        applicant.BrokerContactRole__c = 'Partner';
        applicant.PhoneNumber__c = '501234569';
        applicant.CountryCode__c = '971';

        RFI__c rfi = TestDataFactory.createRFIForSMS(app);

        Map<Id, List<BrokerApplicant__c>> applicantsByApp = new Map<Id, List<BrokerApplicant__c>>{
            app.Id => new List<BrokerApplicant__c>{applicant}
        };

        Test.startTest();
        SMSHandler.getRFIReminderSMS(new List<RFI__c>{rfi}, applicantsByApp);
        Test.stopTest();

        Set<String> recordIds = new Set<String>{String.valueOf(app.Id), String.valueOf(applicant.Id)};

        List<IntegrationRecord__c> integrationRecords = [SELECT Id, RecordId__c, Param1__c, Param2__c, LongTextParam1__c FROM IntegrationRecord__c
            WHERE RecordId__c IN :recordIds AND Type__c = 'SMS_NOTIFICATION_INTEGRATION'];

        System.assertEquals(2, integrationRecords.size(), 'Two RFI SMS records should be created.');

        Map<String, IntegrationRecord__c> smsRecordsById = new Map<String, IntegrationRecord__c>();

        for (IntegrationRecord__c record : integrationRecords) {
            smsRecordsById.put(record.RecordId__c, record);
            System.assertEquals(SMS_SENDER, record.Param1__c);
            System.assertEquals('Application ' + app.ApplicationNumber__c +', login ' + Label.BAPP_BloomConnectLoginPageLink, record.LongTextParam1__c);
        }

        System.assert(smsRecordsById.containsKey(String.valueOf(app.Id)));
        System.assert(smsRecordsById.containsKey(String.valueOf(applicant.Id)));

        System.assertEquals('971501234568', smsRecordsById.get(String.valueOf(app.Id)).Param2__c);
        System.assertEquals('971501234569', smsRecordsById.get(String.valueOf(applicant.Id)).Param2__c);
    }

    @IsTest
    static void testLeasingPaymentReminderSMS() {

        PaymentPlanSchedule__c schedule = getLeasingScheduleForSMS();

        schedule.LeasingOrder__r.Account__r.PersonMobilePhone = '0501234567';

        Test.startTest();
        SMSHandler.getLeasingPaymentReminderSMS(new List<PaymentPlanSchedule__c>{schedule});
        Test.stopTest();

        List<IntegrationRecord__c> integrationRecords = [SELECT Id, RecordId__c, Param1__c, Param2__c, LongTextParam1__c FROM IntegrationRecord__c
         WHERE RecordId__c = :schedule.Id AND Type__c = 'SMS_NOTIFICATION_INTEGRATION'];

        System.assertEquals(1, integrationRecords.size(), 'One leasing reminder SMS should be created.');
        System.assertEquals(SMS_SENDER, integrationRecords[0].Param1__c);
        System.assertEquals('971501234567', integrationRecords[0].Param2__c);

        System.assert(integrationRecords[0].LongTextParam1__c.contains('Dear Valued Tenant'));
        System.assert(integrationRecords[0].LongTextParam1__c.contains('AED'));
        System.assert(integrationRecords[0].LongTextParam1__c.contains('MK-0410'));
        System.assert(integrationRecords[0].LongTextParam1__c.contains('Bloom Central'));
    }

    @IsTest
    static void testInvalidLeasingPaymentReminderSMS() {

        PaymentPlanSchedule__c schedule = getLeasingScheduleForSMS();

        // Scenario 1: Non-UAE phone number
        PaymentPlanSchedule__c invalidPhone = schedule.clone(true, true, false, false);

        invalidPhone.LeasingOrder__r.Account__r.PersonMobilePhone = '919876543210';
        invalidPhone.LeasingOrder__r.Account__r.Phone = '919876543210';

        // Scenario 2: Missing phone number
        PaymentPlanSchedule__c blankPhone = schedule.clone(true, true, false, false);

        blankPhone.LeasingOrder__r.Account__r.PersonMobilePhone = null;
        blankPhone.LeasingOrder__r.Account__r.Phone = null;

        // Scenario 3: Cancelled leasing order
        PaymentPlanSchedule__c cancelledSchedule = schedule.clone(true, true, false, false);

        cancelledSchedule.LeasingOrder__r.Status__c = 'Cancelled';

        // Scenario 4: Terminated leasing order
        PaymentPlanSchedule__c terminatedSchedule = schedule.clone(true, true, false, false);

        terminatedSchedule.LeasingOrder__r.Status__c = 'Terminated';

        Test.startTest();
        SMSHandler.getLeasingPaymentReminderSMS(new List<PaymentPlanSchedule__c>{
            invalidPhone, blankPhone, cancelledSchedule, terminatedSchedule
        });
        Test.stopTest();

        List<IntegrationRecord__c> integrationRecords = [
            SELECT Id, RecordId__c
            FROM IntegrationRecord__c
            WHERE RecordId__c = :schedule.Id
            AND Type__c = 'SMS_NOTIFICATION_INTEGRATION'
        ];

        System.assertEquals(0, integrationRecords.size(), 'SMS should not be created for invalid schedules.');
    }

    private static PaymentPlanSchedule__c getLeasingScheduleForSMS() {

        return [SELECT Id, Name, DueDate__c, DueAmount__c, Amount__c, PaymentStartDate__c, LeasingOrder__c,
            LeasingOrder__r.Status__c, LeasingOrder__r.Account__c, LeasingOrder__r.Account__r.PersonMobilePhone,
            LeasingOrder__r.Account__r.Phone, LeasingOrder__r.Unit__r.Name, LeasingOrder__r.Unit__r.LeasingUnitNumber__c,
            LeasingOrder__r.Project__r.Name, LeasingOrder__r.PropertyName__c
            FROM PaymentPlanSchedule__c WHERE LeasingOrder__r.Name = 'LO-TEST-001'
            AND Name = 'Year 1 - Payment 1' LIMIT 1];
    }
}