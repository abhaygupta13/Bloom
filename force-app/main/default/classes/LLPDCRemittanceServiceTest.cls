@isTest
private class LLPDCRemittanceServiceTest {

    @testSetup
    static void setupData() {
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'PersonAccount');
        Account acc = new Account(
            RecordTypeId = personAccountRecordTypeId,
            LastName = 'Test Landlord Service',
            PersonEmail = 'testservice@example.com',
            Phone = '971501234567'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Test Leasing Opp Service',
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
            Name = 'Carmona',
            Leasing_Company__c = company.Id
        );
        insert proj;

        Unit__c unit = new Unit__c(
            Name = 'Carmona-U101',
            SAP_Unit_Number__c = 'SAP-CU101',
            Project__c = proj.Id,
            IsThirdParty__c = true,
            PropertyUsage__c = 'Residential',
            UnitType__c = 'Apartment'
        );
        insert unit;

        LeasingOrder__c lo = new LeasingOrder__c(
            Name = 'LO-TEST-SRV',
            Opportunity__c = opp.Id,
            Account__c = acc.Id,
            Unit__c = unit.Id,
            CollectionMethod__c = 'Submitted to Landlord',
            LeasingContractMonths__c = 12
        );
        insert lo;

        LLPDCRemittance__c rem = new LLPDCRemittance__c(
            LeasingOrder__c = lo.Id,
            ChequeNumber__c = 'CHQ-SRV-01',
            ChequeDate__c = Date.today().addMonths(1),
            Amount__c = 25000,
            BankName__c = 'Emirates NBD',
            Status__c = 'Cheque collected by Bloom'
        );
        insert rem;
    }

    @isTest
    static void testRemittanceService() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c WHERE Name = 'LO-TEST-SRV' LIMIT 1];

        Test.startTest();
        LLPDCRemittanceService srv = LLPDCRemittanceService.getInstance();
        List<LLPDCRemittance__c> remList = srv.getRemittancesByLeasingOrderId(lo.Id);
        Boolean hasRem = srv.hasRemittances(lo.Id);
        List<LLPDCRemittance__c> bulkList = srv.getRemittancesByLeasingOrderIds(new Set<Id>{ lo.Id });
        
        // Null checks
        List<LLPDCRemittance__c> nullList = srv.getRemittancesByLeasingOrderId(null);
        Boolean nullHas = srv.hasRemittances(null);
        List<LLPDCRemittance__c> emptyBulk = srv.getRemittancesByLeasingOrderIds(new Set<Id>());
        Test.stopTest();

        System.assertEquals(1, remList.size(), 'Should find 1 remittance record');
        System.assertEquals(true, hasRem, 'Should return true for hasRemittances');
        System.assertEquals(1, bulkList.size(), 'Should find 1 remittance in bulk call');
        System.assertEquals(0, nullList.size(), 'Null order id should return empty list');
        System.assertEquals(false, nullHas, 'Null order id should return false');
        System.assertEquals(0, emptyBulk.size(), 'Empty set should return empty list');
    }

    @isTest
    static void testValidateAllChequesRemitted() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c WHERE Name = 'LO-TEST-SRV' LIMIT 1];
        LLPDCRemittanceService srv = LLPDCRemittanceService.getInstance();

        // 1. Create 2 payment plan schedules
        PaymentPlanSchedule__c pps1 = new PaymentPlanSchedule__c(
            LeasingOrder__c = lo.Id,
            Name = 'Year 1 - Payment 1',
            Amount__c = 12500,
            Schedule_End_Date__c = Date.today().addMonths(3)
        );
        PaymentPlanSchedule__c pps2 = new PaymentPlanSchedule__c(
            LeasingOrder__c = lo.Id,
            Name = 'Year 1 - Payment 2',
            Amount__c = 12500,
            Schedule_End_Date__c = Date.today().addMonths(6)
        );
        insert new List<PaymentPlanSchedule__c>{ pps1, pps2 };

        // Currently 1 remittance exists from setup (unlinked)
        // With 2 schedules and 1 remittance, validation should fail
        Test.startTest();
        String errorMsg = srv.validateAllChequesRemitted(lo.Id);
        System.assertNotEquals(null, errorMsg, 'Should return error when cheques are partially filled');

        // Tag the existing remittance to pps1
        LLPDCRemittance__c existingRem = [SELECT Id, PaymentPlanSchedule__c FROM LLPDCRemittance__c WHERE LeasingOrder__c = :lo.Id LIMIT 1];
        existingRem.PaymentPlanSchedule__c = pps1.Id;
        update existingRem;

        // Insert second remittance for pps2
        LLPDCRemittance__c rem2 = new LLPDCRemittance__c(
            LeasingOrder__c = lo.Id,
            PaymentPlanSchedule__c = pps2.Id,
            ChequeNumber__c = 'CHQ-SRV-02',
            ChequeDate__c = Date.today().addMonths(6),
            Amount__c = 12500,
            BankName__c = 'FAB',
            Status__c = 'Cheque collected by Bloom'
        );
        insert rem2;

        // Now all schedules have remittances -> should return null
        String successMsg = srv.validateAllChequesRemitted(lo.Id);
        System.assertEquals(null, successMsg, 'Should return null when all cheques are remitted');

        // Null check
        System.assertEquals(null, srv.validateAllChequesRemitted(null), 'Null LO Id should return null');
        Test.stopTest();
    }
}