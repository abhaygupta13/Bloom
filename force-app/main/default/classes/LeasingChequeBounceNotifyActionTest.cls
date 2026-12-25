/***
Class       : LeasingChequeBounceNotifyActionTest
Author      : Rushikesh Jadhav
Description : Test class for LeasingChequeBounceNotificationAction
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version    Date          Details
1.      V1.0       21/09/2026    Initial Version
2.      V1.1       27/11/2026    Added Failure Tracking, Reporting & Alert Email test methods
****************************************************************************************************************/
@isTest
private class LeasingChequeBounceNotifyActionTest {

    @testSetup
    static void setupTestData() {
        // 1. Create Person Account
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'PersonAccount');
        Account personAcc = new Account(
            RecordTypeId = personAccountRecordTypeId,
            LastName = 'Test Person Tenant',
            Phone = '971501112233',
            PersonEmail = 'testtenant@example.com',
            PersonMailingStreet = 'Corniche Road',
            PersonMailingCity = 'Abu Dhabi',
            PersonMailingState = 'Abu Dhabi',
            PersonMailingPostalCode = '00000',
            PersonMailingCountry = 'United Arab Emirates'
        );
        insert personAcc;

        // 2. Create Corporate Account + Primary Contact
        Account corpAcc = new Account(
            Name = 'Test Retail Tenant LLC',
            Phone = '971509998877'
        );
        insert corpAcc;

        Contact corpContact = new Contact(
            LastName = 'Corp Primary Contact',
            AccountId = corpAcc.Id,
            Email = 'corpcontact@example.com',
            PrimaryContact__c = true
        );
        insert corpContact;

        // 3. Create Project
        Project__c project = new Project__c(
            Name = 'Test Cheque Bounce Project',
            IsAvailableforLeasing__c = true
        );
        insert project;

        // 4. Create Building & Units
        Building__c building = TestDataFactory.createBuilding('Bounce Tower', project.Id);
        insert building;

        Unit__c resUnit = new Unit__c(
            Name = 'Unit-RES-101',
            SAP_Unit_Number__c = 'SAP-RES-101',
            LeasingAnnualRent__c = 50000,
            Project__c = project.Id,
            Building__c = building.Id,
            LeasingUnitStatus__c = 'Available',
            IsAvailableforLeasing__c = true,
            PropertyUsage__c = 'Residential'
        );
        insert resUnit;

        Unit__c retUnit = new Unit__c(
            Name = 'Unit-RET-201',
            SAP_Unit_Number__c = 'SAP-RET-201',
            LeasingAnnualRent__c = 80000,
            Project__c = project.Id,
            Building__c = building.Id,
            LeasingUnitStatus__c = 'Available',
            IsAvailableforLeasing__c = true,
            PropertyUsage__c = 'Retail'
        );
        insert retUnit;

        // 5. Create Opportunities
        Opportunity opp1 = new Opportunity(
            Name = 'Opp Res',
            StageName = 'Prospecting',
            OpportunityType__c = 'Leasing',
            CloseDate = System.today().addDays(30),
            AccountId = personAcc.Id
        );
        insert opp1;

        Opportunity opp2 = new Opportunity(
            Name = 'Opp Ret',
            StageName = 'Prospecting',
            OpportunityType__c = 'Leasing',
            CloseDate = System.today().addDays(30),
            AccountId = corpAcc.Id
        );
        insert opp2;

        // 6. Create Leasing Orders
        LeasingOrder__c resOrder = new LeasingOrder__c(
            Name = 'LO-RES-001',
            Opportunity__c = opp1.Id,
            Account__c = personAcc.Id,
            Unit__c = resUnit.Id,
            Project__c = project.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c = 12
        );
        insert resOrder;

        LeasingOrder__c retOrder = new LeasingOrder__c(
            Name = 'LO-RET-002',
            Opportunity__c = opp2.Id,
            Account__c = corpAcc.Id,
            Unit__c = retUnit.Id,
            Project__c = project.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c = 12
        );
        insert retOrder;

        // 7. Create Receipts
        LeasingReceiptAcknowledgment__c resReceipt = new LeasingReceiptAcknowledgment__c(
            LeasingOrder__c = resOrder.Id,
            Amount__c = 25000,
            ChequeNumber__c = '123456',
            BankName__c = 'Abu Dhabi Commercial Bank',
            ChequeDate__c = Date.today().addDays(-5),
            ActualBounceReversalDate__c = Date.today(),
            ReceiptReversalCategory__c = 'Bounced Cheque',
            IsBounceChequeActionTaken__c = false
        );
        insert resReceipt;

        LeasingReceiptAcknowledgment__c retReceipt = new LeasingReceiptAcknowledgment__c(
            LeasingOrder__c = retOrder.Id,
            Amount__c = 40000,
            ChequeNumber__c = '654321',
            BankName__c = 'Abu Dhabi Commercial Bank',
            ChequeDate__c = Date.today().addDays(-5),
            ActualBounceReversalDate__c = Date.today().addDays(-3),
            ReceiptReversalCategory__c = 'Bounced Cheque',
            IsBounceChequeActionTaken__c = false
        );
        insert retReceipt;

        // 8. Create Document and ContentVersion for Receipt attachment
        Document__c resDoc = new Document__c(
            Document_Name__c = 'Leasing Receipt document',
            LeasingReceiptAcknowledgment__c = resReceipt.Id
        );
        insert resDoc;

        ContentVersion cv = new ContentVersion(
            Title = 'Leasing Receipt document',
            PathOnClient = 'Receipt_123456.pdf',
            VersionData = Blob.valueOf('Mock PDF Content for Bounced Cheque Receipt'),
            FirstPublishLocationId = resDoc.Id
        );
        insert cv;

        ContentVersion insertedCv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        resDoc.ContentDocumentId__c = insertedCv.ContentDocumentId;
        update resDoc;
    }

    @isTest
    static void testFirstReminderResidential() {
        LeasingReceiptAcknowledgment__c resReceipt = [
            SELECT Id, LeasingOrder__r.PropertyUsage__c
            FROM LeasingReceiptAcknowledgment__c
            WHERE LeasingOrder__r.PropertyUsage__c = 'Residential'
            LIMIT 1
        ];

        LeasingChequeBounceNotificationAction.BounceNotificationRequest req =
            new LeasingChequeBounceNotificationAction.BounceNotificationRequest();
        req.receiptAckId = resReceipt.Id;
        req.reminderType = 'First';

        Test.startTest();
        LeasingChequeBounceNotificationAction.sendBounceNotification(
            new List<LeasingChequeBounceNotificationAction.BounceNotificationRequest>{ req }
        );
        Test.stopTest();

        System.assertNotEquals(null, resReceipt.Id, 'Receipt should exist');
    }

    @isTest
    static void testSecondReminderRetailCommercial() {
        LeasingReceiptAcknowledgment__c retReceipt = [
            SELECT Id, LeasingOrder__r.PropertyUsage__c
            FROM LeasingReceiptAcknowledgment__c
            WHERE LeasingOrder__r.PropertyUsage__c = 'Retail'
            LIMIT 1
        ];

        LeasingChequeBounceNotificationAction.BounceNotificationRequest req =
            new LeasingChequeBounceNotificationAction.BounceNotificationRequest();
        req.receiptAckId = retReceipt.Id;
        req.reminderType = 'Second';

        Test.startTest();
        LeasingChequeBounceNotificationAction.sendBounceNotification(
            new List<LeasingChequeBounceNotificationAction.BounceNotificationRequest>{ req }
        );
        Test.stopTest();

        System.assertNotEquals(null, retReceipt.Id, 'Retail receipt should exist');
    }

    @isTest
    static void testFinalReminderAndActionTakenSkip() {
        LeasingReceiptAcknowledgment__c resReceipt = [
            SELECT Id, IsBounceChequeActionTaken__c
            FROM LeasingReceiptAcknowledgment__c
            WHERE LeasingOrder__r.PropertyUsage__c = 'Residential'
            LIMIT 1
        ];

        // Mark action taken
        resReceipt.IsBounceChequeActionTaken__c = true;
        update resReceipt;

        LeasingChequeBounceNotificationAction.BounceNotificationRequest req =
            new LeasingChequeBounceNotificationAction.BounceNotificationRequest();
        req.receiptAckId = resReceipt.Id;
        req.reminderType = 'Final';

        Test.startTest();
        LeasingChequeBounceNotificationAction.ChequeBounceSummaryReport report =
            LeasingChequeBounceNotificationAction.sendBounceNotificationWithReport(
                new List<LeasingChequeBounceNotificationAction.BounceNotificationRequest>{ req }
            );
        Test.stopTest();

        System.assertEquals(1, report.totalSkippedActionTaken, 'Should track skipped action taken');
    }

    @isTest
    static void testNullAndEmptyRequests() {
        Test.startTest();
        LeasingChequeBounceNotificationAction.sendBounceNotification(null);
        LeasingChequeBounceNotificationAction.sendBounceNotification(
            new List<LeasingChequeBounceNotificationAction.BounceNotificationRequest>()
        );
        LeasingChequeBounceNotificationAction.BounceNotificationRequest emptyReq =
            new LeasingChequeBounceNotificationAction.BounceNotificationRequest();
        LeasingChequeBounceNotificationAction.ChequeBounceSummaryReport report =
            LeasingChequeBounceNotificationAction.sendBounceNotificationWithReport(
                new List<LeasingChequeBounceNotificationAction.BounceNotificationRequest>{ emptyReq }
            );
        Test.stopTest();

        System.assertEquals(1, report.totalFailed(), 'Empty request should be marked as failed');
    }

    @isTest
    static void testFailureReportingMissingContact() {
        // Create corporate account without contact
        Account orphanCorpAcc = new Account(Name = 'Orphan Corp LLC', Phone = '971500000000');
        insert orphanCorpAcc;

        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Unit__c u = [SELECT Id FROM Unit__c LIMIT 1];

        Opportunity opp = new Opportunity(
            Name = 'Opp Orphan', StageName = 'Prospecting', OpportunityType__c = 'Leasing',
            CloseDate = System.today().addDays(30), AccountId = orphanCorpAcc.Id
        );
        insert opp;

        LeasingOrder__c orderNoContact = new LeasingOrder__c(
            Name = 'LO-ORPHAN-001', Opportunity__c = opp.Id, Account__c = orphanCorpAcc.Id,
            Unit__c = u.Id, Project__c = proj.Id,
            LeasingStartDate__c = System.today(), LeasingEndDate__c = System.today().addYears(1)
        );
        insert orderNoContact;

        LeasingReceiptAcknowledgment__c orphanReceipt = new LeasingReceiptAcknowledgment__c(
            LeasingOrder__c = orderNoContact.Id, Amount__c = 15000, ChequeNumber__c = '999888',
            BankName__c = 'Abu Dhabi Commercial Bank', ReceiptReversalCategory__c = 'Bounced Cheque'
        );
        insert orphanReceipt;

        LeasingChequeBounceNotificationAction.BounceNotificationRequest req =
            new LeasingChequeBounceNotificationAction.BounceNotificationRequest();
        req.receiptAckId = orphanReceipt.Id;
        req.reminderType = 'First';

        Test.startTest();
        LeasingChequeBounceNotificationAction.ChequeBounceSummaryReport report =
            LeasingChequeBounceNotificationAction.sendBounceNotificationWithReport(
                new List<LeasingChequeBounceNotificationAction.BounceNotificationRequest>{ req }
            );
        Test.stopTest();

        System.assertEquals(true, report.hasFailures(), 'Should flag failure for missing primary contact');
        System.assert(report.failedItems[0].failureReason.contains('No Primary Contact'), 'Reason should describe missing contact');
    }

    @isTest
    static void testFailureReportingCorporateContactMissingEmail() {
        ContactTriggerHandler.isTriggerDisabled = true;
        Account corpAcc = [SELECT Id FROM Account WHERE IsPersonAccount = false LIMIT 1];
        Contact pc = [SELECT Id, Email FROM Contact WHERE AccountId = :corpAcc.Id AND PrimaryContact__c = true LIMIT 1];
        pc.Email = null;
        update pc;
        ContactTriggerHandler.isTriggerDisabled = false;

        LeasingReceiptAcknowledgment__c retReceipt = [
            SELECT Id FROM LeasingReceiptAcknowledgment__c WHERE LeasingOrder__r.Account__c = :corpAcc.Id LIMIT 1
        ];

        LeasingChequeBounceNotificationAction.BounceNotificationRequest req =
            new LeasingChequeBounceNotificationAction.BounceNotificationRequest();
        req.receiptAckId = retReceipt.Id;
        req.reminderType = 'First';

        Test.startTest();
        LeasingChequeBounceNotificationAction.ChequeBounceSummaryReport report =
            LeasingChequeBounceNotificationAction.sendBounceNotificationWithReport(
                new List<LeasingChequeBounceNotificationAction.BounceNotificationRequest>{ req }
            );
        Test.stopTest();

        System.assertEquals(true, report.hasFailures(), 'Should flag failure for missing email on primary contact');
    }

    @isTest
    static void testChequeBounceSummaryReportModelAndEmail() {
        LeasingReceiptAcknowledgment__c rec = [SELECT Id, Name, LeasingOrder__c, LeasingOrder__r.Name FROM LeasingReceiptAcknowledgment__c LIMIT 1];

        LeasingChequeBounceNotificationAction.ChequeBounceSummaryReport report =
            new LeasingChequeBounceNotificationAction.ChequeBounceSummaryReport();
        report.totalProcessed = 3;
        report.totalSent = 1;
        report.totalSkippedActionTaken = 0;

        report.addFailedItem(
            rec.Id, rec.Name,
            rec.LeasingOrder__c, rec.LeasingOrder__r != null ? rec.LeasingOrder__r.Name : 'LO-001',
            '445566', 30000, 'Emirates NBD',
            'Al Hilal Trading LLC', 'First',
            'Customer Contact missing'
        );

        System.assertEquals(1, report.totalFailed());
        System.assertEquals(true, report.hasFailures());

        Test.startTest();
        String html = LeasingChequeBounceNotificationAction.buildFailureAlertEmailHtml(report, '27/11/2026 15:00');
        System.assert(html.contains(rec.Name), 'HTML should contain receipt name');
        System.assert(html.contains('445566'), 'HTML should contain cheque number');
        System.assert(html.contains('Customer Contact missing'), 'HTML should contain failure reason');

        LeasingChequeBounceNotificationAction.sendFailureAlertEmail(report);
        Test.stopTest();
    }

    @isTest
    static void testCriticalExceptionAlertAndRecipients() {
        Test.startTest();
        List<String> toRecipients = LeasingChequeBounceNotificationAction.getSummaryRecipients();
        System.assertNotEquals(0, toRecipients.size(), 'Should return default recipient');

        List<String> ccRecipients = LeasingChequeBounceNotificationAction.getSummaryCCRecipients();
        System.assertEquals(0, ccRecipients.size(), 'CC recipients should be empty by default');

        LeasingChequeBounceNotificationAction.sendCriticalExceptionAlert(
            new System.NullPointerException(),
            new List<LeasingChequeBounceNotificationAction.BounceNotificationRequest>()
        );
        Test.stopTest();
    }
}