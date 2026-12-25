/***
Class       : LeasingOrderCategoryBatchTest
Author      : Rushikesh Jadhav
Description : Test class for LeasingOrderCategoryBatch covering all contract lifecycle scenarios including SAP Sync fields
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version         Date            Details
1.      V1.0            26/10/2026      Initial Version
2.      V1.1            04/11/2026      Added Terminated lease test coverage
3.      V1.2            04/11/2026      Added IntegrationStatus / IntegrationMessage SAP sync test coverage
4.      V1.3            04/11/2026      Verified Under Renewal Process to Leased transition for future synced renewal
5.      V1.4            04/11/2026      Added test verifying both Contract ID and Integration Status are mandatory
6.      V1.5            12/11/2026      Updated Current Synced Renewal expected status to Leased
7.      V1.6            13/11/2026      Verified batch execution with partial success DML
****************************************************************************************************************/
@isTest
private class LeasingOrderCategoryBatchTest {

    private static Id getAccountRecordTypeId(String developerName) {
        return [SELECT Id FROM RecordType 
                WHERE SObjectType = 'Account' AND DeveloperName = :developerName 
                LIMIT 1].Id;
    }

    private static Map<String, Object> setupCommonData() {
        Id recordTypeId = getAccountRecordTypeId('OrganizationAccount');
        
        Account acc = new Account(
            RecordTypeId = recordTypeId,
            Name = 'Test Bloom Client'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            AccountId = acc.Id
        );
        insert opp;

        Unit__c unit = new Unit__c(
            Name = 'Test Unit A1',
            SAP_Unit_Number__c = 'SAP-U-1001'
        );
        insert unit;

        Map<String, Object> commonData = new Map<String, Object>();
        commonData.put('Account', acc);
        commonData.put('Opportunity', opp);
        commonData.put('Unit', unit);
        return commonData;
    }

    @isTest
    static void testScenario1ExpiredOverdue() {
        Map<String, Object> data = setupCommonData();
        Opportunity opp = (Opportunity) data.get('Opportunity');
        Unit__c unit = (Unit__c) data.get('Unit');

        Date todayVar = Date.today();

        LeasingOrder__c order = new LeasingOrder__c(
            Name = 'Scenario 1 Lease',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            LeaseType__c = 'New',
            Status__c = 'Leased',
            LeasingStartDate__c = todayVar.addYears(-2),
            LeasingEndDate__c = todayVar.addDays(-15)
        );
        insert order;

        Test.startTest();
        LeasingOrderCategoryBatch batchJob = new LeasingOrderCategoryBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();

        LeasingOrder__c updatedOrder = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :order.Id];
        System.assertEquals('Past', updatedOrder.DateCategory__c);
        System.assertEquals('Due for Renewal', updatedOrder.Status__c);
    }

    @isTest
    static void testScenario2RenewedActive() {
        Map<String, Object> data = setupCommonData();
        Opportunity opp = (Opportunity) data.get('Opportunity');
        Unit__c unit = (Unit__c) data.get('Unit');

        Date todayVar = Date.today();

        LeasingOrder__c originalOrder = new LeasingOrder__c(
            Name = 'Scenario 2 Original Lease',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            LeaseType__c = 'New',
            Status__c = 'Leased',
            LeasingStartDate__c = todayVar.addYears(-2),
            LeasingEndDate__c = todayVar.addDays(-10)
        );
        insert originalOrder;

        LeasingOrder__c renewalOrder = new LeasingOrder__c(
            Name = 'Scenario 2 Renewal Lease',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            MasterLeasingOrder__c = originalOrder.Id,
            LeaseType__c = 'Renewal',
            Status__c = 'Leasing Offer',
            LeasingSAPContractId__c = 'SAP-CONTRACT-1001',
            IntegrationStatus__c = 'Success',
            LeasingStartDate__c = todayVar.addDays(-5),
            LeasingEndDate__c = todayVar.addYears(1)
        );
        insert renewalOrder;

        Test.startTest();
        LeasingOrderCategoryBatch batchJob = new LeasingOrderCategoryBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();

        LeasingOrder__c updatedOriginal = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :originalOrder.Id];
        LeasingOrder__c updatedRenewal = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :renewalOrder.Id];

        System.assertEquals('Past', updatedOriginal.DateCategory__c);
        System.assertEquals('Renewed', updatedOriginal.Status__c);
        System.assertEquals('Current', updatedRenewal.DateCategory__c);
        System.assertEquals('Leased', updatedRenewal.Status__c);
    }

    @isTest
    static void testScenario3RenewalInOfferStage() {
        Map<String, Object> data = setupCommonData();
        Opportunity opp = (Opportunity) data.get('Opportunity');
        Unit__c unit = (Unit__c) data.get('Unit');

        Date todayVar = Date.today();

        LeasingOrder__c originalOrder = new LeasingOrder__c(
            Name = 'Scenario 3 Original Lease',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            LeaseType__c = 'New',
            Status__c = 'Leased',
            LeasingStartDate__c = todayVar.addYears(-2),
            LeasingEndDate__c = todayVar.addDays(-5)
        );
        insert originalOrder;

        // Even with SAP Contract ID copied from parent, if IntegrationStatus is null, it is not synced
        LeasingOrder__c renewalOrder = new LeasingOrder__c(
            Name = 'Scenario 3 Renewal Lease',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            MasterLeasingOrder__c = originalOrder.Id,
            LeaseType__c = 'Renewal',
            Status__c = 'Leasing Offer',
            LeasingSAPContractId__c = 'SAP-CONTRACT-PRE-COPIED',
            IntegrationStatus__c = null,
            LeasingStartDate__c = todayVar.addDays(-4),
            LeasingEndDate__c = todayVar.addYears(1)
        );
        insert renewalOrder;

        Test.startTest();
        LeasingOrderCategoryBatch batchJob = new LeasingOrderCategoryBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();

        LeasingOrder__c updatedOriginal = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :originalOrder.Id];
        LeasingOrder__c updatedRenewal = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :renewalOrder.Id];

        System.assertEquals('Past', updatedOriginal.DateCategory__c);
        System.assertEquals('Due for Renewal', updatedOriginal.Status__c);
        System.assertEquals('Current', updatedRenewal.DateCategory__c);
        System.assertEquals('Under renewal Process', updatedRenewal.Status__c);
    }

    @isTest
    static void testScenario4UpcomingRenewal() {
        Map<String, Object> data = setupCommonData();
        Opportunity opp = (Opportunity) data.get('Opportunity');
        Unit__c unit = (Unit__c) data.get('Unit');

        Date todayVar = Date.today();

        LeasingOrder__c originalOrder = new LeasingOrder__c(
            Name = 'Scenario 4 Original Lease',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            LeaseType__c = 'New',
            Status__c = 'Leased',
            LeasingStartDate__c = todayVar.addMonths(-11),
            LeasingEndDate__c = todayVar.addDays(5)
        );
        insert originalOrder;

        LeasingOrder__c renewalOrder = new LeasingOrder__c(
            Name = 'Scenario 4 Renewal Lease',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            MasterLeasingOrder__c = originalOrder.Id,
            LeaseType__c = 'Renewal',
            Status__c = 'Leasing Offer',
            IntegrationStatus__c = 'Success',
            LeasingSAPContractId__c = 'SAP-CONTRACT-2002',
            LeasingStartDate__c = todayVar.addDays(6),
            LeasingEndDate__c = todayVar.addMonths(12)
        );
        insert renewalOrder;

        // Test starting from 'Under renewal Process' to verify scenario 4 updates it to 'Leased'
        renewalOrder.Status__c = 'Under renewal Process';
        update renewalOrder;

        Test.startTest();
        LeasingOrderCategoryBatch batchJob = new LeasingOrderCategoryBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();

        LeasingOrder__c updatedOriginal = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :originalOrder.Id];
        LeasingOrder__c updatedRenewal = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :renewalOrder.Id];

        System.assertEquals('Current', updatedOriginal.DateCategory__c);
        System.assertEquals('Leased', updatedOriginal.Status__c);
        System.assertEquals('Future', updatedRenewal.DateCategory__c);
        System.assertEquals('Leased', updatedRenewal.Status__c);
    }

    @isTest
    static void testScenario5TerminatedLease() {
        Map<String, Object> data = setupCommonData();
        Opportunity opp = (Opportunity) data.get('Opportunity');
        Unit__c unit = (Unit__c) data.get('Unit');

        Date todayVar = Date.today();

        LeasingOrder__c terminatedOrder = new LeasingOrder__c(
            Name = 'Terminated Lease Test',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            LeaseType__c = 'New',
            LeasingStartDate__c = todayVar.addYears(-2),
            LeasingEndDate__c = todayVar.addDays(-30)
        );
        insert terminatedOrder;

        // Trigger on insert forces status to 'Leasing Offer'; update sets it to 'Terminated'
        terminatedOrder.Status__c = 'Terminated';
        update terminatedOrder;

        Test.startTest();
        LeasingOrderCategoryBatch batchJob = new LeasingOrderCategoryBatch(terminatedOrder.Id);
        Database.executeBatch(batchJob);
        Test.stopTest();

        LeasingOrder__c updatedOrder = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :terminatedOrder.Id];
        // Date category must be Past, but Status must remain Terminated
        System.assertEquals('Past', updatedOrder.DateCategory__c);
        System.assertEquals('Terminated', updatedOrder.Status__c);
    }

    @isTest
    static void testScenario6IntegrationMessageSync() {
        Map<String, Object> data = setupCommonData();
        Opportunity opp = (Opportunity) data.get('Opportunity');
        Unit__c unit = (Unit__c) data.get('Unit');

        Date todayVar = Date.today();

        LeasingOrder__c orderWithMessage = new LeasingOrder__c(
            Name = 'Integration Message Test',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            LeaseType__c = 'Renewal',
            Status__c = 'Leasing Offer',
            LeasingSAPContractId__c = 'SAP-MSG-1001',
            IntegrationMessage__c = 'Instance 1020/R10000950 renewed successfully',
            LeasingStartDate__c = todayVar.addDays(-2),
            LeasingEndDate__c = todayVar.addYears(1)
        );
        insert orderWithMessage;

        Test.startTest();
        LeasingOrderCategoryBatch batchJob = new LeasingOrderCategoryBatch(orderWithMessage.Id);
        Database.executeBatch(batchJob);
        Test.stopTest();

        LeasingOrder__c updatedOrder = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :orderWithMessage.Id];
        System.assertEquals('Current', updatedOrder.DateCategory__c);
        System.assertEquals('Leased', updatedOrder.Status__c);
    }

    @isTest
    static void testMissingContractIdNotSynced() {
        Map<String, Object> data = setupCommonData();
        Opportunity opp = (Opportunity) data.get('Opportunity');
        Unit__c unit = (Unit__c) data.get('Unit');

        Date todayVar = Date.today();

        // Has IntegrationStatus = Success, but LeasingSAPContractId__c is null
        LeasingOrder__c orderNoContract = new LeasingOrder__c(
            Name = 'No Contract Test',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            LeaseType__c = 'Renewal',
            Status__c = 'Leasing Offer',
            LeasingSAPContractId__c = null,
            IntegrationStatus__c = 'Success',
            LeasingStartDate__c = todayVar.addDays(-2),
            LeasingEndDate__c = todayVar.addYears(1)
        );
        insert orderNoContract;

        Test.startTest();
        LeasingOrderCategoryBatch batchJob = new LeasingOrderCategoryBatch(orderNoContract.Id);
        Database.executeBatch(batchJob);
        Test.stopTest();

        LeasingOrder__c updatedOrder = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :orderNoContract.Id];
        // Without contract ID, must NOT be Leased, must stay Under renewal Process
        System.assertEquals('Current', updatedOrder.DateCategory__c);
        System.assertEquals('Under renewal Process', updatedOrder.Status__c);
    }

    @isTest
    static void testSpecificRecordBatch() {
        Map<String, Object> data = setupCommonData();
        Opportunity opp = (Opportunity) data.get('Opportunity');
        Unit__c unit = (Unit__c) data.get('Unit');

        LeasingOrder__c order = new LeasingOrder__c(
            Name = 'Single Record Test',
            Opportunity__c = opp.Id,
            Unit__c = unit.Id,
            LeasingStartDate__c = Date.today().addMonths(-12),
            LeasingEndDate__c = Date.today().addDays(-1)
        );
        insert order;

        Test.startTest();
        LeasingOrderCategoryBatch batchJob = new LeasingOrderCategoryBatch(order.Id);
        Database.executeBatch(batchJob);
        Test.stopTest();

        LeasingOrder__c updated = [SELECT Id, DateCategory__c, Status__c FROM LeasingOrder__c WHERE Id = :order.Id];
        System.assertEquals('Past', updated.DateCategory__c);
        System.assertEquals('Due for Renewal', updated.Status__c);
    }

    @isTest
    static void testScheduler() {
        Test.startTest();
        String cronExpr = '0 0 23 * * ?';
        String jobId = System.schedule('TestLeasingCategoryBatchJob', cronExpr, new LeasingOrderCategoryBatch());
        Test.stopTest();

        System.assertNotEquals(null, jobId);
    }
}