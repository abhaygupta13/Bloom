/**
* @File Name : LLChequeHandoverAckControllerTest.cls
* @Description : Test class for LLChequeHandoverAckController
* @Author : Bloom Properties
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Oct 7, 2026 |   | Initial Version
**/
@isTest
private class LLChequeHandoverAckControllerTest {

    @testSetup
    static void setupData() {
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'PersonAccount');
        Account acc = new Account(
            RecordTypeId = personAccountRecordTypeId,
            LastName = 'Landlord Test Tenant',
            PersonEmail = 'tenant@example.com',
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
            Leasing_Company__c = company.Id,
            City__c = 'Abu Dhabi'
        );
        insert proj;

        Unit__c unit = new Unit__c(
            Name = 'Cordoba-U101',
            SAP_Unit_Number__c = 'SAP-U101',
            Project__c = proj.Id,
            IsThirdParty__c = true,
            PropertyUsage__c = 'Residential',
            UnitType__c = 'Apartment',
            LandlordName__c = 'John Landlord',
            LandlordSAPBPNumber__c = 'BP-1002'
        );
        insert unit;

        LeasingOrder__c lo = new LeasingOrder__c(
            Name = 'LO-TEST-002',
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
            Amount__c = 25000,
            PaymentStartDate__c = System.today().addMonths(3)
        );
        insert pps;

        Document__c doc = new Document__c(
            LeasingOrder__c = lo.Id,
            Document_Name__c = 'Cheque Handed Over to Landlord'
        );
        insert doc;

        LLPDCRemittance__c rem = new LLPDCRemittance__c(
            LeasingOrder__c = lo.Id,
            PaymentPlanSchedule__c = pps.Id,
            ChequeNumber__c = 'CHQ-2001',
            ChequeDate__c = System.today().addDays(30),
            BankName__c = 'Abu Dhabi Commercial Bank',
            Amount__c = 25000,
            Status__c = 'Received'
        );
        insert rem;
    }

    @isTest
    static void testVisualforceController() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];

        Test.startTest();
        PageReference pageRef = Page.LLChequeHandoverAck;
        pageRef.getParameters().put('id', lo.Id);
        Test.setCurrentPage(pageRef);

        ApexPages.StandardController sc = new ApexPages.StandardController(lo);
        LLChequeHandoverAckController controller = new LLChequeHandoverAckController(sc);
        LLChequeHandoverAckController defaultCtrl = new LLChequeHandoverAckController();
        Test.stopTest();

        System.assertNotEquals(null, controller.order, 'Order should be loaded');
        System.assertEquals(1, controller.chequeList.size(), 'Should load 1 remittance cheque');
        System.assertEquals(1, controller.chequeWrapperList.size(), 'Should load 1 remittance wrapper');
        System.assertEquals('CHQ-2001', controller.chequeWrapperList[0].chequeNumber, 'Cheque number should match');
        System.assertEquals(25000, controller.totalChequeAmount, 'Total cheque amount should match');
        System.assertEquals('John Landlord', controller.landlordName, 'Landlord name should match');
        System.assertNotEquals(null, controller.todayDateFormatted, 'Date should be formatted');
    }
}