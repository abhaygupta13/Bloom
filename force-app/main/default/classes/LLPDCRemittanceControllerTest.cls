/**
* @File Name : LLPDCRemittanceControllerTest.cls
* @Description : Test class for LLPDCRemittanceController
* @Author : Bloom Properties
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Oct 5, 2026 |   | Initial Version
* 1.1 | Oct 8, 2026 |   | Added tests for batch save, 3-stage status lifecycle, and multi-doc envelope
**/
@isTest
private class LLPDCRemittanceControllerTest {

    @testSetup
    static void setupData() {
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'PersonAccount');
        Account acc = new Account(
            RecordTypeId = personAccountRecordTypeId,
            LastName = 'Test Landlord Tenant',
            PersonEmail = 'test@example.com',
            Phone = '971501234567'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Test Leasing Opp',
            StageName = 'Prospecting',
            OpportunityType__c = 'Leasing',
            CloseDate = System.today().addDays(30),
            AccountId = acc.Id
        );
        insert opp;

        Company__c company = new Company__c(
            Name = 'Bloom Holding',
            LeasingPostingClosureDate__c = Date.today().addDays(-100)
        );
        insert company;

        Project__c proj = new Project__c(
            Name = 'Cordoba',
            Leasing_Company__c = company.Id
        );
        insert proj;

        Unit__c unit = new Unit__c(
            Name = 'Cordoba-U101',
            SAP_Unit_Number__c = 'SAP-U101',
            Project__c = proj.Id,
            IsThirdParty__c = true,
            PropertyUsage__c = 'Residential',
            UnitType__c = 'Apartment'
        );
        insert unit;

        LeasingOrder__c lo = new LeasingOrder__c(
            Name = 'LO-TEST-001',
            Opportunity__c = opp.Id,
            Account__c = acc.Id,
            Unit__c = unit.Id,
            CollectionMethod__c = 'Submitted to Landlord',
            AnnualRent__c = 100000,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1)
        );
        insert lo;

        PaymentPlanSchedule__c pps = new PaymentPlanSchedule__c(
            Name = 'Installment 1',
            LeasingOrder__c = lo.Id,
            Amount__c = 50000,
            PaymentStartDate__c = System.today().addMonths(3)
        );
        insert pps;

        // Scanned cheque copy placeholder & content
        ContentVersion scanCv = new ContentVersion(
            Title = 'Scanned Cheque Copy',
            PathOnClient = 'ChequeScan.pdf',
            VersionData = Blob.valueOf('Scanned Cheque PDF Content'),
            IsMajorVersion = true
        );
        insert scanCv;
        Id scanConDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :scanCv.Id].ContentDocumentId;

        Document__c doc = new Document__c(
            LeasingOrder__c = lo.Id,
            Document_Name__c = 'Cheque Handed Over to Landlord',
            ContentDocumentId__c = scanConDocId
        );
        insert doc;

        LLPDCRemittance__c rem = new LLPDCRemittance__c(
            LeasingOrder__c = lo.Id,
            PaymentPlanSchedule__c = pps.Id,
            ChequeNumber__c = 'CHQ-1001',
            ChequeDate__c = System.today().addDays(30),
            BankName__c = 'First Abu Dhabi Bank',
            Amount__c = 50000,
            Status__c = 'Cheque collected by Bloom'
        );
        insert rem;
    }

    @isTest
    static void testGetInitData() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];

        Test.startTest();
        LLPDCRemittanceController.InitDataWrapper result = LLPDCRemittanceController.getInitData(lo.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result wrapper should not be null');
        System.assertEquals(true, result.isThirdParty, 'Unit should be 3rd party');
        System.assertEquals(true, result.isTaggingEnabled, 'Tagging should be enabled for 3rd Party + Submitted to Landlord');
        System.assertEquals(1, result.paymentSchedules.size(), 'Should return 1 payment plan schedule');
    }

    @isTest
    static void testSaveAndDeleteRemittance() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];
        PaymentPlanSchedule__c pps = [SELECT Id FROM PaymentPlanSchedule__c LIMIT 1];

        LLPDCRemittance__c remittance = new LLPDCRemittance__c(
            LeasingOrder__c = lo.Id,
            PaymentPlanSchedule__c = pps.Id,
            ChequeNumber__c = 'CHQ-998877',
            ChequeDate__c = System.today().addDays(15),
            BankName__c = 'First Abu Dhabi Bank',
            Amount__c = 50000,
            Remarks__c = 'Cheque collected for Landlord'
        );

        Test.startTest();
        LLPDCRemittance__c saved = LLPDCRemittanceController.saveRemittance(remittance);
        System.assertNotEquals(null, saved.Id, 'Remittance record should have an Id after insert');
        System.assertEquals('Cheque collected by Bloom', saved.Status__c, 'Status should default to Cheque collected by Bloom');

        LLPDCRemittanceController.deleteRemittance(saved.Id);
        Test.stopTest();

        List<LLPDCRemittance__c> remList = [SELECT Id FROM LLPDCRemittance__c WHERE Id = :saved.Id];
        System.assertEquals(0, remList.size(), 'Remittance record should be deleted');
    }

    @isTest
    static void testSaveRemittancesBatch() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];
        PaymentPlanSchedule__c pps = [SELECT Id FROM PaymentPlanSchedule__c LIMIT 1];

        List<LLPDCRemittance__c> batchList = new List<LLPDCRemittance__c>{
            new LLPDCRemittance__c(
                PaymentPlanSchedule__c = pps.Id,
                ChequeNumber__c = 'BATCH-001',
                ChequeDate__c = System.today().addDays(60),
                BankName__c = 'ADCB',
                Amount__c = 25000
            ),
            new LLPDCRemittance__c(
                ChequeNumber__c = 'BATCH-002',
                ChequeDate__c = System.today().addDays(90),
                BankName__c = 'ADCB',
                Amount__c = 25000
            )
        };

        Test.startTest();
        List<LLPDCRemittance__c> savedBatch = LLPDCRemittanceController.saveRemittancesBatch(batchList, lo.Id);
        Test.stopTest();

        System.assertEquals(2, savedBatch.size(), 'Should have saved 2 batch records');
        for (LLPDCRemittance__c r : savedBatch) {
            System.assertNotEquals(null, r.Id, 'Should have Id after batch save');
            System.assertEquals('Cheque collected by Bloom', r.Status__c, 'Batch save should default status to Cheque collected by Bloom');
        }
    }

    @isTest
    static void testTaggingValidationFailure() {
        // Create an ineligible order (not 3rd party)
        LeasingOrder__c lo = [SELECT Id, Unit__c FROM LeasingOrder__c LIMIT 1];
        Unit__c u = [SELECT Id, IsThirdParty__c FROM Unit__c WHERE Id = :lo.Unit__c];
        u.IsThirdParty__c = false;
        update u;

        PaymentPlanSchedule__c pps = [SELECT Id FROM PaymentPlanSchedule__c LIMIT 1];

        LLPDCRemittance__c remittance = new LLPDCRemittance__c(
            LeasingOrder__c = lo.Id,
            PaymentPlanSchedule__c = pps.Id,
            ChequeNumber__c = 'CHQ-FAIL-1',
            ChequeDate__c = System.today().addDays(10),
            Amount__c = 25000
        );

        Test.startTest();
        try {
            LLPDCRemittanceController.saveRemittance(remittance);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (Exception ex) {
            System.assert(ex.getMessage() != null, 'Exception expected for ineligible order tagging');
        }
        Test.stopTest();
    }

    @isTest
    static void testDocuSignAndLandlordDetails() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];

        Test.startTest();
        Map<String, String> details = LLPDCRemittanceController.getLandlordDetails(lo.Id);
        System.assertNotEquals(null, details, 'Details should not be null');

        String docuSignResult = LLPDCRemittanceController.sendHandoverAckDocuSign(lo.Id, 'landlord@test.com', 'Test Landlord');
        Test.stopTest();

        System.assertEquals('SUCCESS', docuSignResult, 'Should return success');

        // Remittances should be auto-updated to 'Submitted to Landlord'
        List<LLPDCRemittance__c> remList = [SELECT Id, Status__c FROM LLPDCRemittance__c WHERE LeasingOrder__c = :lo.Id];
        System.assert(!remList.isEmpty(), 'Remittances should exist');
        for (LLPDCRemittance__c r : remList) {
            System.assertEquals('Submitted to Landlord', r.Status__c, 'Status should be Submitted to Landlord after sending DocuSign');
        }
    }

    @isTest
    static void testHandleDocuSignCompleted() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];

        ContentVersion cv = new ContentVersion(
            Title = 'Rental Cheque Handover Acknowledgement - Signed Test',
            PathOnClient = 'Rental_Cheque_Handover_Acknowledgement_Signed.pdf',
            VersionData = Blob.valueOf('Signed Test Content'),
            IsMajorVersion = true
        );
        insert cv;
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;

        insert new ContentDocumentLink(
            ContentDocumentId = conDocId,
            LinkedEntityId = lo.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );

        dfsle__EnvelopeStatus__c env = new dfsle__EnvelopeStatus__c(
            dfsle__SourceId__c = lo.Id,
            dfsle__Status__c = 'Sent'
        );
        insert env;

        Test.startTest();
        env.dfsle__Status__c = 'Completed';
        update env;
        Test.stopTest();

        List<Document__c> signedDocs = [
            SELECT Id, Document_Name__c, ContentDocumentId__c 
            FROM Document__c 
            WHERE LeasingOrder__c = :lo.Id AND Document_Name__c = 'Cheque Handed Over to Landlord - Signed'
        ];
        System.assertEquals(1, signedDocs.size(), 'Should have created Cheque Handed Over to Landlord - Signed placeholder');

        // Remittances should be auto-updated to 'Acknowledged by Landlord'
        List<LLPDCRemittance__c> remList = [SELECT Id, Status__c FROM LLPDCRemittance__c WHERE LeasingOrder__c = :lo.Id];
        System.assert(!remList.isEmpty(), 'Remittances should exist');
        for (LLPDCRemittance__c r : remList) {
            System.assertEquals('Acknowledged by Landlord', r.Status__c, 'Status should be Acknowledged by Landlord after DocuSign completion');
        }
        delete env;
    }

    @isTest
    static void testErrorBranches() {
        LeasingOrder__c lo = [SELECT Id, Unit__c FROM LeasingOrder__c LIMIT 1];
        Unit__c unit = [SELECT Id FROM Unit__c WHERE Id = :lo.Unit__c];
        unit.LandlordSAPBPNumber__c = 'BP-LL-999';
        unit.LandlordName__c = 'Test Landlord Owner';
        update unit;

        Account landlordAcc = new Account(
            Name = 'Landlord Corp',
            SAP_BP_No__c = 'BP-LL-999'
        );
        insert landlordAcc;

        Contact landlordContact = new Contact(
            LastName = 'Landlord Contact',
            AccountId = landlordAcc.Id,
            Email = 'landlordcontact@bloom.ae'
        );
        insert landlordContact;

        Test.startTest();
        Map<String, String> details = LLPDCRemittanceController.getLandlordDetails(lo.Id);
        System.assertEquals('landlordcontact@bloom.ae', details.get('landlordEmail'));

        // Validation errors for saveRemittance
        try {
            LLPDCRemittanceController.saveRemittance(new LLPDCRemittance__c());
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.saveRemittance(new LLPDCRemittance__c(LeasingOrder__c = lo.Id));
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.saveRemittance(new LLPDCRemittance__c(LeasingOrder__c = lo.Id, ChequeNumber__c = 'CHQ1'));
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.saveRemittance(new LLPDCRemittance__c(LeasingOrder__c = lo.Id, ChequeNumber__c = 'CHQ1', ChequeDate__c = Date.today(), Amount__c = 0));
        } catch (Exception ex) {}

        // Batch validation errors
        try {
            LLPDCRemittanceController.saveRemittancesBatch(new List<LLPDCRemittance__c>(), lo.Id);
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.saveRemittancesBatch(new List<LLPDCRemittance__c>{
                new LLPDCRemittance__c()
            }, lo.Id);
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.saveRemittancesBatch(new List<LLPDCRemittance__c>{
                new LLPDCRemittance__c(ChequeNumber__c = 'CHQ1')
            }, lo.Id);
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.saveRemittancesBatch(new List<LLPDCRemittance__c>{
                new LLPDCRemittance__c(ChequeNumber__c = 'CHQ1', ChequeDate__c = Date.today(), Amount__c = -10)
            }, lo.Id);
        } catch (Exception ex) {}

        // Null error branches
        try {
            LLPDCRemittanceController.getInitData(null);
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.saveRemittance(null);
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.deleteRemittance(null);
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.getLandlordDetails(null);
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.sendHandoverAckDocuSign(null, null, null);
        } catch (Exception ex) {}

        try {
            LLPDCRemittanceController.saveRemittancesBatch(null, null);
        } catch (Exception ex) {}

        LLPDCRemittanceController.handleDocuSignCompleted(null, null);
        LLPDCRemittanceController.sendEnvelopeAsync(null, null, null, null);
        LLPDCRemittanceController.syncSignedAckDocuments(new Set<Id>{ lo.Id });
        Test.stopTest();
    }
}