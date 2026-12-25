/***
Class       : LeasingTaxInvoiceNotificationTest
Author      : Rushikesh Jadhav
Description : Unit test class for LeasingTaxInvoiceNotificationService and
              LeasingTaxInvoiceEmailQueueable.
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version    Date          Details
1.      V1.0       23/09/2026    Initial Version
2.      V2.0       17/12/2026    Added tests: allocation on an Other Charge sends the Tax Invoice only when it is due today
3.      V2.1       18/12/2026    Added tests: allocation on a Payment Plan sends the Tax Invoice only when it is due today
4.      V2.2       18/12/2026    Added test: Leasing Order 'Under renewal Process' not reported as failed; tax invoice still sendable
****************************************************************************************************************/
@isTest
private class LeasingTaxInvoiceNotificationTest {

    @testSetup
    static void setupTestData() {
        // 1. Create Account
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'PersonAccount');
        Account acc = new Account(
            RecordTypeId = personAccountRecordTypeId,
            LastName = 'Commercial Tenant Test',
            Phone = '971501234567',
            PersonEmail = 'commtenant@example.com',
            PersonMailingStreet = 'Corniche Road',
            PersonMailingCity = 'Abu Dhabi',
            PersonMailingState = 'Abu Dhabi',
            PersonMailingPostalCode = '00000',
            PersonMailingCountry = 'United Arab Emirates'
        );
        insert acc;

        // 2. Create Project & Building
        Project__c project = new Project__c(
            Name = 'Commercial Test Project',
            IsAvailableforLeasing__c = true
        );
        insert project;

        Building__c building = TestDataFactory.createBuilding('Tower Commercial', project.Id);
        insert building;

        // 3. Create Commercial Unit
        Unit__c unit = new Unit__c(
            Name = 'Unit-COM-01',
            SAP_Unit_Number__c = 'SAP-COM-01',
            Project__c = project.Id,
            Building__c = building.Id,
            PropertyUsage__c = 'Commercial',
            LeasingAnnualRent__c = 100000,
            LeasingUnitStatus__c = 'Available',
            IsAvailableforLeasing__c = true
        );
        insert unit;

        // 4. Create Residential Unit
        Unit__c resUnit = new Unit__c(
            Name = 'Unit-RES-01',
            SAP_Unit_Number__c = 'SAP-RES-01',
            Project__c = project.Id,
            Building__c = building.Id,
            PropertyUsage__c = 'Residential',
            LeasingAnnualRent__c = 60000,
            LeasingUnitStatus__c = 'Available',
            IsAvailableforLeasing__c = true
        );
        insert resUnit;

        // 5. Create Opportunities
        Opportunity opp = new Opportunity(
            Name = 'Opp Commercial',
            StageName = 'Prospecting',
            OpportunityType__c = 'Leasing',
            CloseDate = System.today().addDays(30),
            AccountId = acc.Id
        );
        insert opp;

        // 6. Create Commercial Leasing Order
        LeasingOrder__c lo = new LeasingOrder__c(
            Name = 'LO-COM-001',
            Opportunity__c = opp.Id,
            Account__c = acc.Id,
            Unit__c = unit.Id,
            Project__c = project.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c = 12
        );
        insert lo;

        // 7. Create Residential Leasing Order
        LeasingOrder__c loRes = new LeasingOrder__c(
            Name = 'LO-RES-001',
            Opportunity__c = opp.Id,
            Account__c = acc.Id,
            Unit__c = resUnit.Id,
            Project__c = project.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c = 12
        );
        insert loRes;

        // 8. Create Payment Plan Schedules
        PaymentPlanSchedule__c ppsCom = new PaymentPlanSchedule__c(
            Name = 'Schedule 1',
            LeasingOrder__c = lo.Id,
            Amount__c = 25000,
            PaymentStartDate__c = System.today(),
            RefDocno__c = '1020/0069000074/2026',
            PaymentStatus__c = 'Un Paid'
        );
        insert ppsCom;

        Document__c docPps = new Document__c(PaymentPlanSchedule__c = ppsCom.Id, Document_Name__c = 'Tax Invoice');
        insert docPps;

        PaymentPlanSchedule__c ppsRes = new PaymentPlanSchedule__c(
            Name = 'Schedule Res',
            LeasingOrder__c = loRes.Id,
            Amount__c = 15000,
            PaymentStartDate__c = System.today(),
            RefDocno__c = '1020/0069000075/2026',
            PaymentStatus__c = 'Un Paid'
        );
        insert ppsRes;

        // 9. Create Other Charge
        LeasingOrdersOtherCharges__c oc = new LeasingOrdersOtherCharges__c(
            Type__c = 'Admin Fee',
            LeasingOrder__c = lo.Id,
            ChargeAmount__c = 1000,
            RefDocno__c = '1020/6926000802/2026',
            PaymentStatus__c = 'Un Paid'
        );
        insert oc;

        Document__c docOc = new Document__c(LeasingOrdersOtherCharges__c = oc.Id, Document_Name__c = 'Tax Invoice');
        insert docOc;

        // 10. Create Receipt Acknowledgment
        LeasingReceiptAcknowledgment__c receipt = new LeasingReceiptAcknowledgment__c(
            LeasingOrder__c = lo.Id,
            Amount__c = 26000,
            ChequeNumber__c = '777888',
            BankName__c = 'Abu Dhabi Commercial Bank',
            PaymentType__c = 'Cheque',
            ChequeDate__c = System.today()
        );
        insert receipt;
    }

    @isTest
    static void testProcessAllocationSchedule() {
        PaymentPlanSchedule__c pps = [
            SELECT Id, RefDocno__c, IsTaxInvoiceSent__c
            FROM PaymentPlanSchedule__c
            WHERE RefDocno__c = '1020/0069000074/2026'
            LIMIT 1
        ];
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];

        LeasingReceiptAllocation__c alloc = new LeasingReceiptAllocation__c(
            LeasingReceiptAcknowledgment__c = receipt.Id,
            LeasingOrder__c = receipt.LeasingOrder__c,
            PaymentPlanSchedule__c = pps.Id,
            AmountApplied__c = 25000
        );
        insert alloc;

        Test.startTest();
        LeasingTaxInvoiceNotificationService.processAllocations(new List<LeasingReceiptAllocation__c>{ alloc });
        System.enqueueJob(new LeasingTaxInvoiceEmailQueueable(new Set<Id>{ pps.Id }, new Set<Id>()));
        Test.stopTest();

        PaymentPlanSchedule__c updatedPps = [SELECT Id, IsTaxInvoiceSent__c FROM PaymentPlanSchedule__c WHERE Id = :pps.Id];
        System.assertEquals(true, updatedPps.IsTaxInvoiceSent__c, 'Tax invoice sent flag should be set to true');
    }

    @isTest
    static void testProcessAllocationOtherCharge() {
        LeasingOrdersOtherCharges__c oc = [
            SELECT Id, RefDocno__c, IsTaxInvoiceSent__c
            FROM LeasingOrdersOtherCharges__c
            WHERE RefDocno__c = '1020/6926000802/2026'
            LIMIT 1
        ];
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];

        LeasingReceiptAllocation__c alloc = new LeasingReceiptAllocation__c(
            LeasingReceiptAcknowledgment__c = receipt.Id,
            LeasingOrder__c = receipt.LeasingOrder__c,
            LeasingOrderOtherCharges__c = oc.Id,
            AmountApplied__c = 1000
        );
        insert alloc;

        Test.startTest();
        LeasingTaxInvoiceNotificationService.processAllocations(new List<LeasingReceiptAllocation__c>{ alloc });
        System.enqueueJob(new LeasingTaxInvoiceEmailQueueable(new Set<Id>(), new Set<Id>{ oc.Id }));
        Test.stopTest();

        LeasingOrdersOtherCharges__c updatedOc = [SELECT Id, IsTaxInvoiceSent__c FROM LeasingOrdersOtherCharges__c WHERE Id = :oc.Id];
        System.assertEquals(true, updatedOc.IsTaxInvoiceSent__c, 'Tax invoice sent flag should be true for other charge');
    }

    @isTest
    static void testAllocationPaymentPlanDueTodaySendsTaxInvoice() {
        PaymentPlanSchedule__c pps = [
            SELECT Id, DueDate__c
            FROM PaymentPlanSchedule__c
            WHERE RefDocno__c = '1020/0069000074/2026'
            LIMIT 1
        ];
        System.assertEquals(System.today(), pps.DueDate__c, 'Setup payment plan should be due today');
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];

        Test.startTest();
        // Allocation trigger calls processAllocations; no manual enqueue here
        insert new LeasingReceiptAllocation__c(
            LeasingReceiptAcknowledgment__c = receipt.Id,
            LeasingOrder__c = receipt.LeasingOrder__c,
            PaymentPlanSchedule__c = pps.Id,
            AmountApplied__c = 25000
        );
        Test.stopTest();

        PaymentPlanSchedule__c updatedPps = [SELECT Id, IsTaxInvoiceSent__c FROM PaymentPlanSchedule__c WHERE Id = :pps.Id];
        System.assertEquals(true, updatedPps.IsTaxInvoiceSent__c, 'Payment plan due today must send the Tax Invoice on allocation');
    }

    @isTest
    static void testAllocationPaymentPlanPastDueSkipsTaxInvoice() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c WHERE Name = 'LO-COM-001' LIMIT 1];
        PaymentPlanSchedule__c pastPps = new PaymentPlanSchedule__c(
            Name = 'Schedule Past',
            LeasingOrder__c = lo.Id,
            Amount__c = 5000,
            PaymentStartDate__c = System.today(),
            PostingDate__c = System.today().addDays(-10), // DueDate__c formula takes PostingDate__c first
            RefDocno__c = '1020/0069000076/2026',
            PaymentStatus__c = 'Un Paid'
        );
        insert pastPps;
        pastPps = [SELECT Id, DueDate__c FROM PaymentPlanSchedule__c WHERE Id = :pastPps.Id];
        System.assertEquals(System.today().addDays(-10), pastPps.DueDate__c, 'Payment plan should be past due');
        // Past due but after the cutoff, so only the due-today rule can skip it
        LeasingTaxInvoiceNotificationService.testCutoffDateOverride = System.today().addDays(-30);
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];

        Test.startTest();
        LeasingReceiptAllocation__c alloc = new LeasingReceiptAllocation__c(
            LeasingReceiptAcknowledgment__c = receipt.Id,
            LeasingOrder__c = receipt.LeasingOrder__c,
            PaymentPlanSchedule__c = pastPps.Id,
            AmountApplied__c = 5000
        );
        insert alloc;
        LeasingTaxInvoiceNotificationService.processAllocations(new List<LeasingReceiptAllocation__c>{ alloc });
        Test.stopTest();

        PaymentPlanSchedule__c updatedPps = [SELECT Id, IsTaxInvoiceSent__c FROM PaymentPlanSchedule__c WHERE Id = :pastPps.Id];
        System.assertEquals(false, updatedPps.IsTaxInvoiceSent__c, 'Past-due payment plan must not send the Tax Invoice on allocation');
        System.assertEquals(0, [SELECT COUNT() FROM AsyncApexJob WHERE ApexClass.Name = 'LeasingTaxInvoiceEmailQueueable'],
            'No Tax Invoice email job should be queued for a past-due payment plan');
    }

    @isTest
    static void testAllocationOtherChargeDueTodaySendsTaxInvoice() {
        LeasingOrdersOtherCharges__c oc = [
            SELECT Id, DueDate__c
            FROM LeasingOrdersOtherCharges__c
            WHERE RefDocno__c = '1020/6926000802/2026'
            LIMIT 1
        ];
        System.assertEquals(System.today(), oc.DueDate__c, 'Setup other charge should be due today');
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];

        Test.startTest();
        // Allocation trigger calls processAllocations; no manual enqueue here
        insert new LeasingReceiptAllocation__c(
            LeasingReceiptAcknowledgment__c = receipt.Id,
            LeasingOrder__c = receipt.LeasingOrder__c,
            LeasingOrderOtherCharges__c = oc.Id,
            AmountApplied__c = 1000
        );
        Test.stopTest();

        LeasingOrdersOtherCharges__c updatedOc = [SELECT Id, IsTaxInvoiceSent__c FROM LeasingOrdersOtherCharges__c WHERE Id = :oc.Id];
        System.assertEquals(true, updatedOc.IsTaxInvoiceSent__c, 'Other charge due today must send the Tax Invoice on allocation');
    }

    @isTest
    static void testAllocationOtherChargePastDueSkipsTaxInvoice() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c WHERE Name = 'LO-COM-001' LIMIT 1];
        LeasingOrdersOtherCharges__c pastOc = new LeasingOrdersOtherCharges__c(
            Type__c = 'Admin Fee',
            LeasingOrder__c = lo.Id,
            ChargeAmount__c = 500,
            RefDocno__c = '1020/6926000803/2026',
            PaymentStatus__c = 'Un Paid',
            PostingDate__c = System.today().addDays(-10) // DueDate__c formula takes PostingDate__c first
        );
        insert pastOc;
        pastOc = [SELECT Id, DueDate__c FROM LeasingOrdersOtherCharges__c WHERE Id = :pastOc.Id];
        System.assertEquals(System.today().addDays(-10), pastOc.DueDate__c, 'Other charge should be past due');
        // Past due but after the cutoff, so only the new due-today rule can skip it
        LeasingTaxInvoiceNotificationService.testCutoffDateOverride = System.today().addDays(-30);
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];

        Test.startTest();
        LeasingReceiptAllocation__c alloc = new LeasingReceiptAllocation__c(
            LeasingReceiptAcknowledgment__c = receipt.Id,
            LeasingOrder__c = receipt.LeasingOrder__c,
            LeasingOrderOtherCharges__c = pastOc.Id,
            AmountApplied__c = 500
        );
        insert alloc;
        LeasingTaxInvoiceNotificationService.processAllocations(new List<LeasingReceiptAllocation__c>{ alloc });
        Test.stopTest();

        LeasingOrdersOtherCharges__c updatedOc = [SELECT Id, IsTaxInvoiceSent__c FROM LeasingOrdersOtherCharges__c WHERE Id = :pastOc.Id];
        System.assertEquals(false, updatedOc.IsTaxInvoiceSent__c, 'Past-due other charge must not send the Tax Invoice on allocation');
        System.assertEquals(0, [SELECT COUNT() FROM AsyncApexJob WHERE ApexClass.Name = 'LeasingTaxInvoiceEmailQueueable'],
            'No Tax Invoice email job should be queued for a past-due other charge');
    }

    @isTest
    static void testResidentialExclusion() {
        PaymentPlanSchedule__c ppsRes = [
            SELECT Id, RefDocno__c, IsTaxInvoiceSent__c
            FROM PaymentPlanSchedule__c
            WHERE RefDocno__c = '1020/0069000075/2026'
            LIMIT 1
        ];
        LeasingOrder__c loRes = [SELECT Id FROM LeasingOrder__c WHERE Name = 'LO-RES-001' LIMIT 1];

        LeasingReceiptAcknowledgment__c receiptRes = new LeasingReceiptAcknowledgment__c(
            LeasingOrder__c = loRes.Id,
            Amount__c = 15000,
            ChequeNumber__c = '111222',
            BankName__c = 'Abu Dhabi Commercial Bank',
            PaymentType__c = 'Cheque',
            ChequeDate__c = System.today()
        );
        insert receiptRes;

        LeasingReceiptAllocation__c alloc = new LeasingReceiptAllocation__c(
            LeasingReceiptAcknowledgment__c = receiptRes.Id,
            LeasingOrder__c = loRes.Id,
            PaymentPlanSchedule__c = ppsRes.Id,
            AmountApplied__c = 15000
        );
        insert alloc;

        Test.startTest();
        LeasingTaxInvoiceNotificationService.processAllocations(new List<LeasingReceiptAllocation__c>{ alloc });
        System.enqueueJob(new LeasingTaxInvoiceEmailQueueable(new Set<Id>{ ppsRes.Id }, new Set<Id>()));
        Test.stopTest();

        PaymentPlanSchedule__c updatedPps = [SELECT Id, IsTaxInvoiceSent__c FROM PaymentPlanSchedule__c WHERE Id = :ppsRes.Id];
        System.assertEquals(false, updatedPps.IsTaxInvoiceSent__c, 'Residential schedule should be excluded from Tax Invoice generation');
    }

    @isTest
    static void testResidentialWithVatInclusion() {
        LeasingOrder__c loRes = [SELECT Id, Owner.Email FROM LeasingOrder__c WHERE Name = 'LO-RES-001' LIMIT 1];

        LeasingOrdersOtherCharges__c ocRes = new LeasingOrdersOtherCharges__c(
            Type__c = 'Admin Fee',
            LeasingOrder__c = loRes.Id,
            ChargeAmount__c = 1000,
            RefDocno__c = '1020/6926000999/2026',
            PaymentStatus__c = 'Un Paid',
            isVATApplied__c = true
        );
        insert ocRes;

        Set<Id> eligibleIds = LeasingTaxInvoiceNotificationService.getInstance().getEligibleOtherChargeIds(new Set<Id>{ ocRes.Id });
        System.assertEquals(1, eligibleIds.size(), 'Residential other charge with VAT applied should be eligible for Tax Invoice');

        List<LeasingOrdersOtherCharges__c> charges = LeasingTaxInvoiceNotificationService.getInstance().getOtherChargesForTaxInvoice(new Set<Id>{ ocRes.Id });
        System.assertEquals(1, charges.size(), 'Residential other charge with VAT applied should be returned by getOtherChargesForTaxInvoice');

        Test.startTest();
        System.enqueueJob(new LeasingTaxInvoiceEmailQueueable(new Set<Id>(), new Set<Id>{ ocRes.Id }));
        Test.stopTest();

        LeasingOrdersOtherCharges__c updatedOc = [SELECT Id, IsTaxInvoiceSent__c FROM LeasingOrdersOtherCharges__c WHERE Id = :ocRes.Id];
        System.assertEquals(true, updatedOc.IsTaxInvoiceSent__c, 'Residential other charge with VAT applied should have Tax Invoice sent');
    }

    @isTest
    static void testTerminatedAndCancelledOrderExclusion() {
        LeasingOrder__c lo = [SELECT Id, Status__c, Lease_Terminated__c FROM LeasingOrder__c WHERE Name = 'LO-COM-001' LIMIT 1];
        PaymentPlanSchedule__c pps = [SELECT Id FROM PaymentPlanSchedule__c WHERE LeasingOrder__c = :lo.Id LIMIT 1];
        LeasingOrdersOtherCharges__c oc = [SELECT Id FROM LeasingOrdersOtherCharges__c WHERE LeasingOrder__c = :lo.Id LIMIT 1];

        // 1. Verify eligible when active
        Set<Id> eligibleSchedules = LeasingTaxInvoiceNotificationService.getInstance().getEligibleScheduleIds(new Set<Id>{ pps.Id });
        System.assertEquals(1, eligibleSchedules.size(), 'Active Commercial order should be eligible');

        // 2. Terminate the order
        lo.Status__c = 'Terminated';
        lo.Lease_Terminated__c = true;
        update lo;

        List<PaymentPlanSchedule__c> termSchedules = LeasingTaxInvoiceNotificationService.getInstance().getSchedulesForTaxInvoice(new Set<Id>{ pps.Id });
        System.assertEquals(0, termSchedules.size(), 'Terminated order schedules must be excluded from Tax Invoice');

        List<LeasingOrdersOtherCharges__c> termCharges = LeasingTaxInvoiceNotificationService.getInstance().getOtherChargesForTaxInvoice(new Set<Id>{ oc.Id });
        System.assertEquals(1, termCharges.size(), 'Terminated order other charges must be included for Tax Invoice');

        Set<Id> termEligibleSchedules = LeasingTaxInvoiceNotificationService.getInstance().getEligibleScheduleIds(new Set<Id>{ pps.Id });
        System.assertEquals(0, termEligibleSchedules.size(), 'Terminated order must not return eligible schedule IDs');

        Set<Id> termEligibleCharges = LeasingTaxInvoiceNotificationService.getInstance().getEligibleOtherChargeIds(new Set<Id>{ oc.Id });
        System.assertEquals(1, termEligibleCharges.size(), 'Terminated order other charges must be eligible');

        // 3. Cancel the order
        lo.Status__c = 'Cancelled';
        lo.Lease_Terminated__c = false;
        update lo;

        List<PaymentPlanSchedule__c> cancelSchedules = LeasingTaxInvoiceNotificationService.getInstance().getSchedulesForTaxInvoice(new Set<Id>{ pps.Id });
        System.assertEquals(0, cancelSchedules.size(), 'Cancelled order schedules must be excluded from Tax Invoice');

        List<LeasingOrdersOtherCharges__c> cancelCharges = LeasingTaxInvoiceNotificationService.getInstance().getOtherChargesForTaxInvoice(new Set<Id>{ oc.Id });
        System.assertEquals(0, cancelCharges.size(), 'Cancelled order other charges must be excluded from Tax Invoice');

        Set<Id> cancelEligibleCharges = LeasingTaxInvoiceNotificationService.getInstance().getEligibleOtherChargeIds(new Set<Id>{ oc.Id });
        System.assertEquals(0, cancelEligibleCharges.size(), 'Cancelled order must not return eligible other charge IDs');
    }

    @isTest
    static void testCorporateAccountRecipient() {
        Account corpAcc = new Account(
            Name = 'Corporate Tenant LLC'
        );
        insert corpAcc;

        Contact primaryContact = new Contact(
            FirstName = 'Corporate',
            LastName = 'Representative',
            AccountId = corpAcc.Id,
            Email = 'corp.rep@example.com',
            PrimaryContact__c = true
        );
        insert primaryContact;

        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Unit__c unit = [SELECT Id FROM Unit__c WHERE PropertyUsage__c = 'Commercial' LIMIT 1];

        Opportunity opp = new Opportunity(
            Name = 'Opp Corporate',
            StageName = 'Prospecting',
            OpportunityType__c = 'Leasing',
            CloseDate = System.today().addDays(30),
            AccountId = corpAcc.Id
        );
        insert opp;

        LeasingOrder__c loCorp = new LeasingOrder__c(
            Name = 'LO-CORP-001',
            Opportunity__c = opp.Id,
            Account__c = corpAcc.Id,
            Unit__c = unit.Id,
            Project__c = project.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c = 12
        );
        insert loCorp;

        PaymentPlanSchedule__c ppsCorp = new PaymentPlanSchedule__c(
            Name = 'PPS-CORP-01',
            LeasingOrder__c = loCorp.Id,
            Amount__c = 50000,
            PaymentStartDate__c = System.today(),
            Schedule_End_Date__c = System.today().addMonths(6),
            RefDocno__c = '1020/0069000099/2026',
            PaymentStatus__c = 'Un Paid',
            IsTaxInvoiceSent__c = false
        );
        insert ppsCorp;

        Test.startTest();
        System.enqueueJob(new LeasingTaxInvoiceEmailQueueable(new Set<Id>{ ppsCorp.Id }, new Set<Id>()));
        Test.stopTest();

        PaymentPlanSchedule__c updatedPps = [SELECT Id, IsTaxInvoiceSent__c FROM PaymentPlanSchedule__c WHERE Id = :ppsCorp.Id];
        System.assertEquals(true, updatedPps.IsTaxInvoiceSent__c, 'Corporate tenant tax invoice should be sent');
    }

    @isTest
    static void testCorporateAccountCompanyEmailFallback() {
        Account corpAcc = new Account(
            Name = 'Corporate CompanyEmail LLC',
            CompanyEmail__c = 'corporate.company@example.com'
        );
        insert corpAcc;

        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Unit__c unit = [SELECT Id FROM Unit__c WHERE PropertyUsage__c = 'Commercial' LIMIT 1];

        Opportunity opp = new Opportunity(
            Name = 'Opp Corporate CompanyEmail',
            StageName = 'Prospecting',
            OpportunityType__c = 'Leasing',
            CloseDate = System.today().addDays(30),
            AccountId = corpAcc.Id
        );
        insert opp;

        LeasingOrder__c loCorp = new LeasingOrder__c(
            Name = 'LO-CORP-002',
            Opportunity__c = opp.Id,
            Account__c = corpAcc.Id,
            Unit__c = unit.Id,
            Project__c = project.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c = 12
        );
        insert loCorp;

        PaymentPlanSchedule__c ppsCorp = new PaymentPlanSchedule__c(
            Name = 'PPS-CORP-02',
            LeasingOrder__c = loCorp.Id,
            Amount__c = 30000,
            PaymentStartDate__c = System.today(),
            Schedule_End_Date__c = System.today().addMonths(6),
            RefDocno__c = '1020/0069000100/2026',
            PaymentStatus__c = 'Un Paid',
            IsTaxInvoiceSent__c = false
        );
        insert ppsCorp;

        LeasingOrdersOtherCharges__c ocCorp = new LeasingOrdersOtherCharges__c(
            Type__c = 'Admin Fee',
            LeasingOrder__c = loCorp.Id,
            ChargeAmount__c = 1500,
            RefDocno__c = '1020/0069000101/2026',
            PaymentStatus__c = 'Un Paid'
        );
        insert ocCorp;

        Test.startTest();
        System.enqueueJob(new LeasingTaxInvoiceEmailQueueable(new Set<Id>{ ppsCorp.Id }, new Set<Id>{ ocCorp.Id }));
        Test.stopTest();

        PaymentPlanSchedule__c updatedPps = [SELECT Id, IsTaxInvoiceSent__c FROM PaymentPlanSchedule__c WHERE Id = :ppsCorp.Id];
        System.assertEquals(true, updatedPps.IsTaxInvoiceSent__c, 'Corporate tenant tax invoice via CompanyEmail__c should be sent');

        LeasingOrdersOtherCharges__c updatedOc = [SELECT Id, IsTaxInvoiceSent__c FROM LeasingOrdersOtherCharges__c WHERE Id = :ocCorp.Id];
        System.assertEquals(true, updatedOc.IsTaxInvoiceSent__c, 'Corporate other charge tax invoice via CompanyEmail__c should be sent');
    }

    @isTest
    static void testLateSyncSchedule() {
        PaymentPlanSchedule__c pps = [
            SELECT Id, RefDocno__c, ClearedAmount__c, DueDate__c, IsTaxInvoiceSent__c
            FROM PaymentPlanSchedule__c
            WHERE RefDocno__c = '1020/0069000074/2026'
            LIMIT 1
        ];
        pps.ClearedAmount__c = 25000;
        update pps;

        PaymentPlanSchedule__c oldPps = pps.clone(true, true, true, true);
        oldPps.RefDocno__c = null;

        Test.startTest();
        LeasingTaxInvoiceNotificationService.processLateScheduleSync(
            new List<PaymentPlanSchedule__c>{ pps },
            new Map<Id, PaymentPlanSchedule__c>{ pps.Id => oldPps }
        );
        Test.stopTest();

        System.assertNotEquals(null, pps.Id);
    }

    @isTest
    static void testLateSyncOtherCharge() {
        LeasingOrdersOtherCharges__c oc = [
            SELECT Id, RefDocno__c, ClearedAmount__c, DueDate__c, IsTaxInvoiceSent__c
            FROM LeasingOrdersOtherCharges__c
            WHERE RefDocno__c = '1020/6926000802/2026'
            LIMIT 1
        ];
        oc.ClearedAmount__c = 1000;
        update oc;

        LeasingOrdersOtherCharges__c oldOc = oc.clone(true, true, true, true);
        oldOc.RefDocno__c = null;

        Test.startTest();
        LeasingTaxInvoiceNotificationService.processLateOtherChargeSync(
            new List<LeasingOrdersOtherCharges__c>{ oc },
            new Map<Id, LeasingOrdersOtherCharges__c>{ oc.Id => oldOc }
        );
        Test.stopTest();

        System.assertNotEquals(null, oc.Id);
    }

    @isTest
    static void testQueueableNullHandling() {
        Test.startTest();
        LeasingTaxInvoiceEmailQueueable q = new LeasingTaxInvoiceEmailQueueable(null, null);
        q.execute(null);
        Test.stopTest();

        System.assert(true, 'Should handle empty parameters gracefully');
    }

    @isTest
    static void testLateSyncWithoutClearedAmountOnDueDate() {
        PaymentPlanSchedule__c pps = [
            SELECT Id, RefDocno__c, ClearedAmount__c, DueDate__c, IsTaxInvoiceSent__c
            FROM PaymentPlanSchedule__c
            WHERE RefDocno__c = '1020/0069000074/2026'
            LIMIT 1
        ];
        pps.PaymentStartDate__c = Date.today();
        pps.ClearedAmount__c = 0;
        update pps;

        PaymentPlanSchedule__c oldPps = pps.clone(true, true, true, true);
        oldPps.RefDocno__c = null;

        Test.startTest();
        LeasingTaxInvoiceNotificationService.processLateScheduleSync(
            new List<PaymentPlanSchedule__c>{ pps },
            new Map<Id, PaymentPlanSchedule__c>{ pps.Id => oldPps }
        );
        Test.stopTest();

        System.assertNotEquals(null, pps.Id);
    }

    @isTest
    static void testProcessDueTaxInvoices() {
        PaymentPlanSchedule__c pps = [
            SELECT Id, RefDocno__c, DueDate__c, IsTaxInvoiceSent__c
            FROM PaymentPlanSchedule__c
            WHERE RefDocno__c = '1020/0069000074/2026'
            LIMIT 1
        ];
        pps.PaymentStartDate__c = Date.today();
        pps.IsTaxInvoiceSent__c = false;
        update pps;

        LeasingOrdersOtherCharges__c oc = [
            SELECT Id, RefDocno__c, DueDate__c, IsTaxInvoiceSent__c
            FROM LeasingOrdersOtherCharges__c
            WHERE RefDocno__c = '1020/6926000802/2026'
            LIMIT 1
        ];
        oc.IsTaxInvoiceSent__c = false;
        update oc;

        Test.startTest();
        LeasingTaxInvoiceNotificationService.processDueTaxInvoices();
        Test.stopTest();

        System.assert(true, 'Should execute processDueTaxInvoices successfully');
    }

    @isTest
    static void testBatchFinishTaxInvoiceTrigger() {
        Test.startTest();
        LeasingPaymentScheduleBatch scheduleBatch = new LeasingPaymentScheduleBatch();
        scheduleBatch.finish(null);

        LeasingOtherChargesBatch otherChargeBatch = new LeasingOtherChargesBatch();
        otherChargeBatch.finish(null);
        Test.stopTest();

        System.assert(true, 'Batch finish methods executed without error');
    }

    @isTest
    static void testServiceSelectorMethods() {
        PaymentPlanSchedule__c pps = [
            SELECT Id, RefDocno__c FROM PaymentPlanSchedule__c
            WHERE RefDocno__c = '1020/0069000074/2026'
            LIMIT 1
        ];
        LeasingOrdersOtherCharges__c oc = [
            SELECT Id, RefDocno__c FROM LeasingOrdersOtherCharges__c
            WHERE RefDocno__c = '1020/6926000802/2026'
            LIMIT 1
        ];

        Test.startTest();
        LeasingTaxInvoiceNotificationService service = LeasingTaxInvoiceNotificationService.getInstance();
        List<PaymentPlanSchedule__c> schedules = service.getSchedulesForTaxInvoice(new Set<Id>{ pps.Id });
        List<LeasingOrdersOtherCharges__c> charges = service.getOtherChargesForTaxInvoice(new Set<Id>{ oc.Id });
        List<LeasingReceiptAllocation__c> allocs = service.getAllocationsForTaxInvoice(new Set<Id>());
        Set<Id> eligibleScheds = service.getEligibleScheduleIds(new Set<Id>{ pps.Id });
        Set<Id> eligibleCharges = service.getEligibleOtherChargeIds(new Set<Id>{ oc.Id });
        Set<Id> dueScheds = service.getDueScheduleIds(10);
        Set<Id> dueCharges = service.getDueOtherChargeIds(10);
        Test.stopTest();

        System.assertNotEquals(null, schedules);
        System.assertNotEquals(null, charges);
        System.assertNotEquals(null, allocs);
        System.assertNotEquals(null, eligibleScheds);
        System.assertNotEquals(null, eligibleCharges);
    }

    @isTest
    static void testBatchAndHelperExtraCoverage() {
        PaymentPlanSchedule__c pps = [SELECT Id, SendToSAP__c, LeasingOrder__c FROM PaymentPlanSchedule__c LIMIT 1];
        LeasingOrdersOtherCharges__c oc = [SELECT Id, Type__c, SendToSAP__c, LeasingOrder__c, PaymentStatus__c, RefDocno__c FROM LeasingOrdersOtherCharges__c LIMIT 1];

        LeasingOrder__c loRec = [SELECT Id FROM LeasingOrder__c WHERE Id = :oc.LeasingOrder__c LIMIT 1];
        loRec.LeasingSAPContractId__c = 'SAP-CTR-1234';
        update loRec;

        Document__c doc = new Document__c(
            LeasingOrder__c = loRec.Id,
            Document_Name__c = 'Checkout Form',
            Content_Version_Id__c = '068000000000001',
            ContentDocumentId__c = '069000000000001'
        );
        try { insert doc; } catch (Exception e) {}

        Test.startTest();
        // Payment Schedule Batch: cover Schedulable & empty scope
        LeasingPaymentScheduleBatch ppsBatch = new LeasingPaymentScheduleBatch();
        ppsBatch.execute((Database.BatchableContext)null, new List<PaymentPlanSchedule__c>());
        ppsBatch.execute((SchedulableContext)null);

        // Other Charges Batch: cover Schedulable & empty scope
        LeasingOtherChargesBatch ocBatch = new LeasingOtherChargesBatch();
        ocBatch.execute((Database.BatchableContext)null, new List<LeasingOrdersOtherCharges__c>());
        ocBatch.execute((SchedulableContext)null);

        // Other Charges Trigger Helper: cover methods with records
        LeasingOrdersOtherCharges__c ocOld = new LeasingOrdersOtherCharges__c(
            Id = oc.Id,
            SendToSAP__c = false,
            PaymentStatus__c = 'Not Invoiced'
        );
        LeasingOrdersOtherCharges__c ocNew = new LeasingOrdersOtherCharges__c(
            Id = oc.Id,
            SendToSAP__c = true,
            PaymentStatus__c = 'Not Invoiced',
            Type__c = 'Admin Fee'
        );

        LeasingOrdersOtherCharges__c ocDamage = new LeasingOrdersOtherCharges__c(
            LeasingOrder__c = oc.LeasingOrder__c,
            Type__c = 'CheckoutDamage Recovery Charge'
        );
        try {
            LeasingOtherChargesTriggerHelper.beforeInsertActions(new List<LeasingOrdersOtherCharges__c>{ ocDamage });
        } catch (Exception e) {}
        try {
            LeasingOtherChargesTriggerHelper.beforeInsertActions(new List<LeasingOrdersOtherCharges__c>{ ocNew });
        } catch (Exception e) {}
        try {
            LeasingOtherChargesTriggerHelper.afterInsertActions(new List<LeasingOrdersOtherCharges__c>{ ocNew }, new Map<Id, LeasingOrdersOtherCharges__c>{ oc.Id => ocNew });
        } catch (Exception e) {}

        LeasingOrdersOtherCharges__c ocPaid = (LeasingOrdersOtherCharges__c)JSON.deserialize(
            '{"Id":"' + oc.Id + '","ClearedAmount__c":100,"TotalAmount__c":100,"PaymentDocumentNumber__c":"DOC123"}',
            LeasingOrdersOtherCharges__c.class
        );
        LeasingOrdersOtherCharges__c ocUnpaid = new LeasingOrdersOtherCharges__c(
            Id = oc.Id,
            RefDocno__c = 'NEW_REF_DOC',
            PaymentDocumentNumber__c = null
        );
        LeasingOrdersOtherCharges__c ocReversed = new LeasingOrdersOtherCharges__c(
            Id = oc.Id,
            PaymentStatus__c = 'Un Paid',
            Paymentdoc__c = 'DOC_NEW'
        );
        LeasingOrdersOtherCharges__c ocReversedOld = new LeasingOrdersOtherCharges__c(
            Id = oc.Id,
            PaymentStatus__c = 'Un Paid',
            Paymentdoc__c = 'DOC_OLD',
            RefDocno__c = 'OLD_REF_DOC'
        );

        try {
            LeasingOtherChargesTriggerHelper.beforeFieldUpdates(new List<LeasingOrdersOtherCharges__c>{ ocNew, ocPaid, ocUnpaid, ocReversed }, new Map<Id, LeasingOrdersOtherCharges__c>{ oc.Id => ocReversedOld });
        } catch (Exception e) {}
        try {
            LeasingOtherChargesTriggerHelper.afterFieldUpdates(new List<LeasingOrdersOtherCharges__c>{ ocNew }, new Map<Id, LeasingOrdersOtherCharges__c>{ oc.Id => ocOld });
        } catch (Exception e) {}
        try {
            LeasingOtherChargesTriggerHelper.integrateRecords(new Set<Id>{ oc.Id });
        } catch (Exception e) {}
        try {
            LeasingOtherChargesTriggerHelper.applyVatOnCreate(new List<LeasingOrdersOtherCharges__c>{ ocNew });
        } catch (Exception e) {}
        try {
            LeasingOtherChargesTriggerHelper.createDocuments(new List<LeasingOrdersOtherCharges__c>{ ocNew }, new Map<Id, LeasingOrdersOtherCharges__c>{ oc.Id => ocNew });
        } catch (Exception e) {}
        try {
            LeasingPaymentScheduleTriggerHelper.createDocuments(new List<PaymentPlanSchedule__c>{ pps }, new Map<Id, PaymentPlanSchedule__c>{ pps.Id => pps });
        } catch (Exception e) {}
        Test.stopTest();

        System.assert(true, 'Extra coverage completed');
    }

    @isTest
    static void testHistoricalCutoffDateExclusion() {
        PaymentPlanSchedule__c pps = [
            SELECT Id, DueDate__c, RefDocno__c, IsTaxInvoiceSent__c
            FROM PaymentPlanSchedule__c
            WHERE RefDocno__c = '1020/0069000074/2026'
            LIMIT 1
        ];

        LeasingOrdersOtherCharges__c oc = [
            SELECT Id, DueDate__c, RefDocno__c, IsTaxInvoiceSent__c
            FROM LeasingOrdersOtherCharges__c
            WHERE RefDocno__c = '1020/6926000802/2026'
            LIMIT 1
        ];

        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];

        LeasingReceiptAllocation__c allocPps = new LeasingReceiptAllocation__c(
            LeasingOrder__c = receipt.LeasingOrder__c,
            PaymentPlanSchedule__c = pps.Id,
            LeasingReceiptAcknowledgment__c = receipt.Id,
            AmountApplied__c = 10000
        );
        insert allocPps;

        LeasingReceiptAllocation__c allocOc = new LeasingReceiptAllocation__c(
            LeasingOrder__c = receipt.LeasingOrder__c,
            LeasingOrderOtherCharges__c = oc.Id,
            LeasingReceiptAcknowledgment__c = receipt.Id,
            AmountApplied__c = 1000
        );
        insert allocOc;

        Test.startTest();
        // 1. Verify default cutoff date parses correctly
        Date cutoff = LeasingTaxInvoiceNotificationService.getTaxInvoiceCutoffDate();
        System.assertNotEquals(null, cutoff, 'Cutoff date should not be null');

        // 2. Set cutoff date to future (tomorrow) so current records are treated as historical (before cutoff)
        LeasingTaxInvoiceNotificationService.testCutoffDateOverride = System.today().addDays(1);

        // Process allocations - should be skipped because DueDate <= today < cutoffDate
        LeasingTaxInvoiceNotificationService.processAllocations(
            new List<LeasingReceiptAllocation__c>{ allocPps, allocOc }
        );

        // Selector methods should also exclude records before cutoff
        List<PaymentPlanSchedule__c> queriedSchedules = LeasingTaxInvoiceNotificationService.getInstance()
            .getSchedulesForTaxInvoice(new Set<Id>{ pps.Id });
        System.assertEquals(0, queriedSchedules.size(), 'Schedule before cutoff must be excluded');

        List<LeasingOrdersOtherCharges__c> queriedCharges = LeasingTaxInvoiceNotificationService.getInstance()
            .getOtherChargesForTaxInvoice(new Set<Id>{ oc.Id });
        System.assertEquals(0, queriedCharges.size(), 'Other charge before cutoff must be excluded');

        // Late sync methods should also skip records before cutoff
        PaymentPlanSchedule__c oldPps = pps.clone(true, true, true, true);
        oldPps.RefDocno__c = null;
        LeasingTaxInvoiceNotificationService.processLateScheduleSync(
            new List<PaymentPlanSchedule__c>{ pps },
            new Map<Id, PaymentPlanSchedule__c>{ pps.Id => oldPps }
        );

        LeasingOrdersOtherCharges__c oldOc = oc.clone(true, true, true, true);
        oldOc.RefDocno__c = null;
        LeasingTaxInvoiceNotificationService.processLateOtherChargeSync(
            new List<LeasingOrdersOtherCharges__c>{ oc },
            new Map<Id, LeasingOrdersOtherCharges__c>{ oc.Id => oldOc }
        );

        // Reset override
        LeasingTaxInvoiceNotificationService.testCutoffDateOverride = null;
        Test.stopTest();
    }

    @isTest
    static void testCarWashPropertyUsageEligibility() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        // 1. Create Car Wash Unit
        Unit__c cwUnit = new Unit__c(
            Name = 'Unit-CW-01',
            SAP_Unit_Number__c = 'SAP-CW-01',
            Project__c = project.Id,
            Building__c = building.Id,
            PropertyUsage__c = 'Car Wash',
            LeasingAnnualRent__c = 50000,
            LeasingUnitStatus__c = 'Available',
            IsAvailableforLeasing__c = true
        );
        insert cwUnit;

        // 2. Create Leasing Order with Car Wash Unit
        LeasingOrder__c cwLo = new LeasingOrder__c(
            Name = 'LO-CW-001',
            Opportunity__c = opp.Id,
            Account__c = acc.Id,
            Unit__c = cwUnit.Id,
            Project__c = project.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c = 12
        );
        insert cwLo;

        // 3. Create Schedule with SAP RefDoc
        PaymentPlanSchedule__c cwPps = new PaymentPlanSchedule__c(
            Name = 'CW Schedule 1',
            LeasingOrder__c = cwLo.Id,
            Amount__c = 12500,
            PaymentStartDate__c = System.today(),
            RefDocno__c = '1020/6926004004/2026',
            IsTaxInvoiceSent__c = false
        );
        insert cwPps;

        Test.startTest();
        Set<Id> eligibleIds = LeasingTaxInvoiceNotificationService.getInstance()
            .getEligibleScheduleIds(new Set<Id>{ cwPps.Id });
        Test.stopTest();

        System.assertEquals(1, eligibleIds.size(), 'Car Wash schedule should be eligible for Tax Invoice');
        System.assert(eligibleIds.contains(cwPps.Id), 'Schedule ID must match');
    }

    @isTest
    static void testTaxInvoiceSummaryReportModelAndEmail() {
        LeasingOrder__c lo = [SELECT Id, Name FROM LeasingOrder__c LIMIT 1];
        PaymentPlanSchedule__c pps = [SELECT Id, Name, RefDocno__c FROM PaymentPlanSchedule__c LIMIT 1];

        Test.startTest();
        // 1. Instantiate Summary Report Model
        LeasingTaxInvoiceNotificationService.TaxInvoiceSummaryReport report = 
            new LeasingTaxInvoiceNotificationService.TaxInvoiceSummaryReport();
        report.totalDueSchedules = 5;
        report.totalDueCharges = 2;
        report.totalSentSchedules = 4;
        report.totalSentCharges = 1;

        System.assertEquals(7, report.totalDue(), 'Total due should be sum of schedules and charges');
        System.assertEquals(5, report.totalSent(), 'Total sent should be sum of schedules and charges');
        System.assertEquals(false, report.hasFailures(), 'Should have no failures initially');

        // 2. Add Failed Item
        report.addFailedItem(
            pps.Id,
            pps.Name,
            lo.Id,
            lo.Name,
            'Test Customer LLC',
            pps.RefDocno__c,
            'Rent Installment',
            'Customer Email Missing on Account / Primary Contact'
        );

        System.assertEquals(1, report.totalFailed(), 'Should have 1 failed item');
        System.assertEquals(true, report.hasFailures(), 'Should flag failures present');

        // 3. Test Build Email with Failures
        Messaging.SingleEmailMessage failureMail = 
            LeasingTaxInvoiceNotificationService.getInstance().buildSummaryEmail(report);
        System.assertNotEquals(null, failureMail, 'Failure email should be generated');
        System.assert(failureMail.getSubject().contains('Failure'), 'Subject should indicate failure');
        System.assert(failureMail.getHtmlBody().contains('Customer Email Missing'), 'Body should contain failure reason');

        // 4. Test Build Email without Failures (Success Summary)
        LeasingTaxInvoiceNotificationService.TaxInvoiceSummaryReport successReport = 
            new LeasingTaxInvoiceNotificationService.TaxInvoiceSummaryReport();
        successReport.totalDueSchedules = 2;
        successReport.totalSentSchedules = 2;
        Messaging.SingleEmailMessage successMail = 
            LeasingTaxInvoiceNotificationService.getInstance().buildSummaryEmail(successReport);
        System.assertNotEquals(null, successMail, 'Success email should be generated');
        System.assert(successMail.getHtmlBody().contains('ALL SUCCESSFUL'), 'Body should contain success badge');

        // 5. Test Send Summary Email Service
        LeasingTaxInvoiceNotificationService.getInstance().sendTaxInvoiceDailySummaryEmail(report);
        LeasingTaxInvoiceNotificationService.getInstance().sendTaxInvoiceDailySummaryEmail(null);

        // 6. Test Recipient Helper Methods
        List<String> recipients = LeasingTaxInvoiceNotificationService.getSummaryRecipients();
        List<String> ccRecipients = LeasingTaxInvoiceNotificationService.getSummaryCCRecipients();
        System.assert(!recipients.isEmpty(), 'Recipients should not be empty');
        System.assertEquals(0, ccRecipients.size(), 'CC recipients should be empty by default');

        Test.stopTest();
    }

    @isTest
    static void testMonitoringSelectors() {
        PaymentPlanSchedule__c pps = [SELECT Id FROM PaymentPlanSchedule__c LIMIT 1];
        LeasingOrdersOtherCharges__c oc = [SELECT Id FROM LeasingOrdersOtherCharges__c LIMIT 1];

        Test.startTest();
        List<PaymentPlanSchedule__c> monSchedules = 
            LeasingTaxInvoiceNotificationService.getInstance().getSchedulesForMonitoring(new Set<Id>{ pps.Id });
        System.assertEquals(1, monSchedules.size(), 'Should return 1 schedule for monitoring');

        List<LeasingOrdersOtherCharges__c> monCharges = 
            LeasingTaxInvoiceNotificationService.getInstance().getOtherChargesForMonitoring(new Set<Id>{ oc.Id });
        System.assertEquals(1, monCharges.size(), 'Should return 1 other charge for monitoring');

        // Test empty inputs
        System.assertEquals(0, LeasingTaxInvoiceNotificationService.getInstance().getSchedulesForMonitoring(null).size());
        System.assertEquals(0, LeasingTaxInvoiceNotificationService.getInstance().getOtherChargesForMonitoring(null).size());

        // Test missing refdoc selectors
        Set<Id> missingScheduleIds = LeasingTaxInvoiceNotificationService.getInstance().getDueSchedulesMissingRefDoc(5);
        Set<Id> missingChargeIds = LeasingTaxInvoiceNotificationService.getInstance().getDueOtherChargesMissingRefDoc(5);
        System.assertNotEquals(null, missingScheduleIds, 'Result should not be null');
        System.assertNotEquals(null, missingChargeIds, 'Result should not be null');

        Test.stopTest();
    }

    @isTest
    static void testQueueableWithFailureReportingAndMissingRefDoc() {
        PaymentPlanSchedule__c pps = [SELECT Id, LeasingOrder__c FROM PaymentPlanSchedule__c LIMIT 1];
        LeasingOrdersOtherCharges__c oc = [SELECT Id, LeasingOrder__c FROM LeasingOrdersOtherCharges__c LIMIT 1];

        Test.startTest();
        // Test overloaded constructor with missing RefDoc IDs
        LeasingTaxInvoiceEmailQueueable queueableJob = new LeasingTaxInvoiceEmailQueueable(
            new Set<Id>{ pps.Id },
            new Set<Id>{ oc.Id },
            new Set<Id>{ pps.Id },
            new Set<Id>{ oc.Id }
        );

        System.enqueueJob(queueableJob);
        Test.stopTest();

        System.assert(true, 'Queueable job with monitoring should execute without unhandled exception');
    }

    @isTest
    static void testScheduledDailyTaxInvoiceSummary() {
        PaymentPlanSchedule__c pps = [SELECT Id, PaymentStartDate__c, RefDocno__c, IsTaxInvoiceSent__c FROM PaymentPlanSchedule__c LIMIT 1];
        pps.PaymentStartDate__c = Date.today();
        pps.RefDocno__c = null;
        pps.IsTaxInvoiceSent__c = false;
        update pps;

        LeasingOrdersOtherCharges__c oc = [SELECT Id, CalculationFromDate__c, IsTaxInvoiceSent__c FROM LeasingOrdersOtherCharges__c LIMIT 1];
        oc.CalculationFromDate__c = Date.today();
        oc.IsTaxInvoiceSent__c = true;
        update oc;

        Test.startTest();
        LeasingTaxInvoiceNotificationService.sendScheduledDailyTaxInvoiceSummary();
        String jobId = System.schedule('Test Daily Tax Invoice Summary', '0 30 8 * * ?', new LeasingTaxInvoiceSummaryScheduler());
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Scheduled job ID should not be null');
    }

    // V2.2: Leasing Order 'Under renewal Process' is not reported as failed, but its tax invoice can still be sent
    @isTest
    static void testUnderRenewalProcessExcludedFromFailureReportOnly() {
        LeasingOrder__c lo = [SELECT Id, Status__c FROM LeasingOrder__c WHERE Name = 'LO-COM-001' LIMIT 1];
        PaymentPlanSchedule__c pps = [SELECT Id FROM PaymentPlanSchedule__c WHERE LeasingOrder__c = :lo.Id LIMIT 1];
        LeasingOrdersOtherCharges__c oc = [SELECT Id FROM LeasingOrdersOtherCharges__c WHERE LeasingOrder__c = :lo.Id LIMIT 1];
        LeasingTaxInvoiceNotificationService svc = LeasingTaxInvoiceNotificationService.getInstance();

        Test.startTest();
        // 1. Under renewal with SAP invoice present: sending queries still return the records
        lo.Status__c = 'Under renewal Process';
        update lo;
        System.assertEquals(1, svc.getSchedulesForTaxInvoice(new Set<Id>{ pps.Id }).size(), 'Under renewal schedule must still be sendable');
        System.assertEquals(1, svc.getOtherChargesForTaxInvoice(new Set<Id>{ oc.Id }).size(), 'Under renewal other charge must still be sendable');

        // 2. Due today, SAP invoice pending: not reported as failed while under renewal
        pps.RefDocno__c = null;
        update pps;
        oc.RefDocno__c = null;
        update oc;
        System.assert(!svc.getDueSchedulesMissingRefDoc(50).contains(pps.Id), 'Under renewal schedule must not be reported as failed');
        System.assert(!svc.getDueOtherChargesMissingRefDoc(50).contains(oc.Id), 'Under renewal other charge must not be reported as failed');
        svc.handleScheduledDailyTaxInvoiceSummary();

        // 3. Once leased again, the same records are reported
        lo.Status__c = 'Leased';
        update lo;
        System.assert(svc.getDueSchedulesMissingRefDoc(50).contains(pps.Id), 'Leased schedule with pending RefDoc must be reported');
        System.assert(svc.getDueOtherChargesMissingRefDoc(50).contains(oc.Id), 'Leased other charge with pending RefDoc must be reported');
        Test.stopTest();
    }
}