@IsTest
public class LeasingPaymentReminderBatchTest {

    @testSetup
    static void setupData() {
        Account testAcc = new Account(
            Name = 'Test Tenant', 
            PhoneCountryCode__c = '971', 
            Phone__c = '553295298'
        );
        insert testAcc;

        Company__c comp = new Company__c(Name = 'Test Company');
        insert comp;

        Project__c proj = new Project__c(Name = 'Bloom Central', Leasing_Company__c = comp.Id);
        insert proj;

        Unit__c unitRec = new Unit__c(
            Name = 'MK-0410', 
            LeasingUnitNumber__c = 'MK-0410', 
            SAP_Unit_Number__c = 'SAP12345', 
            Project__c = proj.Id,
            PropertyUsage__c = 'Residential'
        );
        insert unitRec;

        LeasingOrder__c lo = new LeasingOrder__c(
            Name = 'LO-TEST-REMINDER',
            Account__c = testAcc.Id,
            Project__c = proj.Id,
            Unit__c = unitRec.Id,
            LeasingSAPContractId__c = 'R10001140',
            IntegrationStatus__c = 'Success'
        );
        insert lo;

        // Ensure Status is Leased and Contract is Signed (trigger on insert defaults to 'Leasing Offer')
        lo.Status__c = 'Leased';
        lo.isLeasingContractSigned__c = true;
        update lo;

        PaymentPlanSchedule__c pps = new PaymentPlanSchedule__c(
            Name = 'Year 1 - Payment 1',
            LeasingOrder__c = lo.Id,
            PaymentStartDate__c = Date.today().addDays(15),
            Amount__c = 50000,
            IntegrationStatus__c = 'Success'
        );
        insert pps;
    }

    @IsTest
    static void testBatchExecution() {
        Test.setMock(HttpCalloutMock.class, new SMSHttpMock());

        Test.startTest();
        LeasingPaymentReminderBatch batch = new LeasingPaymentReminderBatch();
        // Cover early return branch
        batch.execute(null, new List<PaymentPlanSchedule__c>());

        // Cover Cancelled, Terminated, and Unsigned skip branches
        PaymentPlanSchedule__c skippedSchedule = [
            SELECT Id, Name, DueDate__c, PaymentStartDate__c, DueAmount__c, Amount__c,
                   IntegrationStatus__c, LeasingOrder__r.IntegrationStatus__c,
                   LeasingOrder__c, LeasingOrder__r.Status__c, LeasingOrder__r.isLeasingContractSigned__c,
                   LeasingOrder__r.Unit__r.LeasingUnitNumber__c, LeasingOrder__r.Unit__r.Name,
                   LeasingOrder__r.Project__r.Name, LeasingOrder__r.PropertyName__c,
                   LeasingOrder__r.Account__r.Name,
                   LeasingOrder__r.Account__r.isPersonAccount,
                   LeasingOrder__r.Account__r.PersonContactId,
                   LeasingOrder__r.Account__r.PersonMobilePhone, LeasingOrder__r.Account__r.Phone
            FROM PaymentPlanSchedule__c LIMIT 1
        ];
        skippedSchedule.LeasingOrder__r.Status__c = 'Cancelled';
        batch.execute(null, new List<PaymentPlanSchedule__c>{ skippedSchedule });
        skippedSchedule.LeasingOrder__r.Status__c = 'Terminated';
        batch.execute(null, new List<PaymentPlanSchedule__c>{ skippedSchedule });
        skippedSchedule.LeasingOrder__r.Status__c = 'Leased';
        skippedSchedule.LeasingOrder__r.isLeasingContractSigned__c = false;
        skippedSchedule.IntegrationStatus__c = 'Success';
        batch.execute(null, new List<PaymentPlanSchedule__c>{ skippedSchedule });

        Database.executeBatch(batch, 50);
        Test.stopTest();

        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c WHERE Name = 'LO-TEST-REMINDER' LIMIT 1];
        // List<Task> tasks = [SELECT Id, Subject, WhatId, Status FROM Task WHERE WhatId = :lo.Id];
        // System.assert(tasks.size() >= 1, 'Activity Task should be created under Leasing Order');
        // System.assertEquals('SMS Sent: Rent Payment Reminder', tasks[0].Subject);
        // System.assertEquals('Completed', tasks[0].Status);
    }

    @IsTest
    static void testSchedulableExecution() {
        Test.setMock(HttpCalloutMock.class, new SMSHttpMock());

        Test.startTest();
        String cronExp = '0 0 8 * * ?';
        System.schedule('Test Leasing Payment Reminder Batch', cronExp, new LeasingPaymentReminderBatch());
        Test.stopTest();

        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered FROM CronTrigger WHERE CronJobDetail.Name = 'Test Leasing Payment Reminder Batch'];
        System.assertEquals(cronExp, ct.CronExpression);
    }
}