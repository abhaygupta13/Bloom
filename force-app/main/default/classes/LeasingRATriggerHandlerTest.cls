/*****************************************************************************************
Class       : LeasingRATriggerHandlerTest
Author      : 
Description : 
Test Class  : 
Created Date:
History     : 11-12-2026  Added posting period tests for VerifyDate__c (change-only check, BypassPostingPeriodCheck)
*****************************************************************************************/
@isTest
private class LeasingRATriggerHandlerTest {
    @testSetup
    static void dataSetup(){ 
           Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'PersonAccount');
        
        Account acc = new Account(
            RecordTypeId = personAccountRecordTypeId,
            LastName = 'Test Person Account', 
            Phone = '971202520',
            PersonEmail='abc@gmail.com',
            Nationality__c = 'Indian',
            
            PrimaryMobilePhone__pc = '1234567890',
           
            SecondaryMobilePhone__pc = '9876543210',
            
            TertiaryMobilePhone__pc = '1122334455',
            // Required by Account VR Person_Account_Mailing_Address_Required (active in Dev since 2026-11-24)
            PersonMailingStreet = 'Test Street',
            PersonMailingCity = 'Abu Dhabi',
            PersonMailingState = 'Abu Dhabi',
            PersonMailingPostalCode = '00000',
            PersonMailingCountry = 'United Arab Emirates'
        );
        insert acc;
        
        DocumentType__c dc1 = TestDataFactory.createDocumentType('Opportunity', 'Emirates ID');
        dc1.Customer_Type__c = 'Individual';
        insert dc1;
        
        DocumentType__c dc2 = TestDataFactory.createDocumentType('Opportunity', 'Visa');
        dc2.Customer_Type__c = 'Individual';
        insert dc2;
        
        DocumentType__c dc3 = TestDataFactory.createDocumentType('LeasingOrder__c', 'Emirates ID');
        dc3.Customer_Type__c = 'Individual';
        insert dc3;
        
        DocumentType__c dc4 = TestDataFactory.createDocumentType('LeasingOrder__c', 'Visa');
        dc4.Customer_Type__c = 'Individual';
        insert dc4;
        
         DocumentType__c dc5 = TestDataFactory.createDocumentType('LeasingOrder__c', 'Leasing Offer');
        dc5.Customer_Type__c = 'Individual';
        insert dc5;
        
        DocumentType__c dc6 = TestDataFactory.createDocumentType('Opportunity', 'Leasing Offer');
        dc6.Customer_Type__c = 'Individual';
        insert dc6;
        
        
        Opportunity opp = new Opportunity(
            Name='Test Opp',
            StageName='Prospecting',
            OpportunityType__c = 'Leasing',
            CloseDate=System.today().addDays(30),
            AccountId=acc.Id
        );
        insert opp;
        
        Document__c doc = new Document__c(Document_Name__c='testDoc', Opportunity__c=opp.Id);
        insert doc;
        
        //Project__c
        Project__c objProject = new Project__c();
        objProject.Name = 'Test Project';
        objProject.IsAvailableforLeasing__c = true;
        objProject.EjariTawtheeqFee__c = 200;
        objProject.AdminFee__c = 20;
        objProject.LeasingServiceCharge__c = 20;
        objProject.SecurityDeposit__c = 20;
        insert objProject;
        
        Building__c building = TestDataFactory.createBuilding('Building 1', objProject.Id);
        insert building;
        
        Unit__c unitRec = new Unit__c(Name='TestU', LeasingAnnualRent__c=10000,
                                      Project__c= objProject.Id, Building__c = building.Id, LeasingUnitStatus__c = 'Available',
                                      IsAvailableforLeasing__c = true, PropertyUsage__c = 'Commercial' );
        insert unitRec;
        
        LeasingOfferPromotion__c objLeasingOfferPromo = new LeasingOfferPromotion__c();
        objLeasingOfferPromo.Name = 'Test Promo';
        insert objLeasingOfferPromo;
        
        LeasingOfferLines__c objOfferLines = new LeasingOfferLines__c();
        objOfferLines.OfferName__c = objLeasingOfferPromo.Id;
        objOfferLines.OfferValueType__c = '%';
        objOfferLines.OfferValue__c = 1;
        objOfferLines.OfferType__c = 'Additional Discount';
        insert objOfferLines;
        
        // Insert Offer + OfferLine (required for getOfferLineDiscountSum)
        LeasingOffer__c offer = new LeasingOffer__c(Name='TestOffer', LeasingOfferPromotion__c=objLeasingOfferPromo.Id);
        insert offer;
        
        // Insert minimal LeasingOrder
        LeasingOrder__c lo = new LeasingOrder__c(
            Name='Test Contract',
            Opportunity__c = opp.Id,
            Account__c = acc.Id,
            Unit__c = unitRec.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c=12,
            PaymentTerm__c='4 Installments',
            SecurityDeposit__c = 100,
            ExtraChequeFee__c  = 200,
            AdminFee__c = 100,
            FitOutSecurityDeposit__c  = 300,
            EjariTawtheeqFee__c = 200
            
        );
        insert lo;
        
        // Insert sample escalation
        insert new LeasingEscalationSchedule__c(
            LeasingOrder__c = lo.Id, Year__c = 1,
            AfterDiscount__c = 12000
        );

        LeasingReceiptAcknowledgment__c receipt = new LeasingReceiptAcknowledgment__c(
            LeasingOrder__c = lo.Id,
            Amount__c = 10000
        );
        insert receipt;

                List<LeasingOrdersOtherCharges__c> chargesList = new List<LeasingOrdersOtherCharges__c>();
        for(Integer i=1; i<=2; i++){
            chargesList.add(new LeasingOrdersOtherCharges__c(
                LeasingOrder__c = lo.Id,
                Type__c = 'Admin Fee',
                ChargeAmount__c = 1000 * i,
                VATAmount__c = 5 * i,
                isVATApplied__c = true
                
            ));
        }
        insert chargesList;

        List<PaymentPlanSchedule__c> schedules = new List<PaymentPlanSchedule__c>();
        for(Integer i = 0; i < 3; i++){
            schedules.add(new PaymentPlanSchedule__c(
                Name = 'Schedule ' + i,
                LeasingOrder__c = lo.Id,
                Amount__c = 2000
            ));
        }
        insert schedules;
        
    }

    @isTest
    static void insertPaymentAllocationTest(){
        LeasingOrder__c order = [Select Id from LeasingOrder__c limit 1];
        LeasingReceiptAcknowledgment__c receipt = [Select id from LeasingReceiptAcknowledgment__c where LeasingOrder__c =: order.Id Limit 1 ];
        receipt.SAPReversalDocumentNumber__c  = '1234';
        update receipt;
    }
    
    @isTest
    static void insertPaymentAllocationTest1(){
        LeasingOrder__c order = [Select Id from LeasingOrder__c limit 1];
        LeasingReceiptAcknowledgment__c receipt = [Select id from LeasingReceiptAcknowledgment__c where LeasingOrder__c =: order.Id Limit 1 ];
        PaymentPlanSchedule__c pps = [Select Id from PaymentPlanSchedule__c limit 1];
        LeasingReceiptAllocation__c allocation = new LeasingReceiptAllocation__c(LeasingOrder__c = order.id, PaymentPlanSchedule__c = pps.id, LeasingReceiptAcknowledgment__c = receipt.Id, AmountApplied__c = 1000);
        insert allocation;
        
        receipt.SAPDocumentNumber__c = '1234';
        update receipt;
    }
    @isTest
    static void insertPaymentAllocationTest2(){
        LeasingOrder__c order = [Select Id from LeasingOrder__c limit 1];
        LeasingReceiptAcknowledgment__c receipt = [Select id from LeasingReceiptAcknowledgment__c where LeasingOrder__c =: order.Id Limit 1 ];
        PaymentPlanSchedule__c pps = [Select Id from PaymentPlanSchedule__c limit 1];
        LeasingReceiptAllocation__c allocation = new LeasingReceiptAllocation__c(LeasingOrder__c = order.id, PaymentPlanSchedule__c = pps.id, LeasingReceiptAcknowledgment__c = receipt.Id, AmountApplied__c = 1000);
        insert allocation;
        
        receipt.SAPReversalDocumentNumber__c = '1234';
        update receipt;
    }

    // ---------- Posting period check on VerifyDate__c (v1.1, 11-12-2026) ----------
    private static final String POSTING_ERROR = 'Posting date is outside the posting range.';

    // Links the test Leasing Order to a Company whose posting period is closed up to the given date.
    private static void closePostingPeriod(Date closureDate){
        Company__c company = new Company__c(Name = 'Test Leasing Company', LeasingPostingClosureDate__c = closureDate);
        insert company;
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        project.Leasing_Company__c = company.Id;
        update project;
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];
        lo.Project__c = project.Id;
        update lo;
    }

    private static LeasingReceiptAcknowledgment__c getReceipt(){
        return [SELECT Id, VerifyDate__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];
    }

    private static String saveAndGetError(LeasingReceiptAcknowledgment__c receipt){
        try {
            update receipt;
            return null;
        } catch (DmlException e) {
            return e.getMessage();
        }
    }

    @isTest
    static void editOtherFieldOnClosedPeriodReceiptAllowedTest(){
        LeasingReceiptAcknowledgment__c receipt = getReceipt();
        receipt.VerifyDate__c = Date.today();
        update receipt;                       // period still open
        closePostingPeriod(Date.today());     // now this month is closed

        Test.startTest();
        receipt = getReceipt();
        receipt.Note__c = 'Edited after period close';
        String error = saveAndGetError(receipt);
        Test.stopTest();

        Assert.isNull(error, 'Editing a non-date field must not fire the posting period check');
        Assert.areEqual('Edited after period close', [SELECT Note__c FROM LeasingReceiptAcknowledgment__c WHERE Id = :receipt.Id].Note__c);
    }

    @isTest
    static void changeVerifyDateIntoClosedPeriodBlockedTest(){
        closePostingPeriod(Date.today());

        Test.startTest();
        LeasingReceiptAcknowledgment__c receipt = getReceipt();
        receipt.VerifyDate__c = Date.today();
        String error = saveAndGetError(receipt);
        Test.stopTest();

        Assert.isNotNull(error, 'Verify Date in a closed period must be blocked');
        Assert.isTrue(error.contains(POSTING_ERROR), 'Unexpected error: ' + error);
    }

    @isTest
    static void changeVerifyDateIntoOpenPeriodAllowedTest(){
        closePostingPeriod(Date.today());

        Test.startTest();
        LeasingReceiptAcknowledgment__c receipt = getReceipt();
        receipt.VerifyDate__c = Date.today().addMonths(1);
        String error = saveAndGetError(receipt);
        Test.stopTest();

        Assert.isNull(error, 'Verify Date in an open period must save');
    }

    @isTest
    static void insertWithVerifyDateInClosedPeriodBlockedTest(){
        closePostingPeriod(Date.today());
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];

        Test.startTest();
        String error;
        try {
            insert new LeasingReceiptAcknowledgment__c(LeasingOrder__c = lo.Id, Amount__c = 500, VerifyDate__c = Date.today());
        } catch (DmlException e) {
            error = e.getMessage();
        }
        Test.stopTest();

        Assert.isNotNull(error, 'Insert with Verify Date in a closed period must be blocked');
        Assert.isTrue(error.contains(POSTING_ERROR), 'Unexpected error: ' + error);
    }

    @isTest
    static void bypassUserCanChangeVerifyDateInClosedPeriodTest(){
        closePostingPeriod(Date.today());

        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User bypassUser = new User(
            ProfileId = adminProfile.Id, LastName = 'BypassPosting', Alias = 'bypPost',
            Email = 'bypass.posting@example.com', Username = 'bypass.posting.' + System.now().getTime() + '@example.com',
            TimeZoneSidKey = 'Asia/Dubai', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        insert bypassUser;
        PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'BypassPostingPeriodCheck' LIMIT 1];
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert new PermissionSetAssignment(AssigneeId = bypassUser.Id, PermissionSetId = ps.Id);
        }

        String error;
        Test.startTest();
        System.runAs(bypassUser) {
            LeasingReceiptAcknowledgment__c receipt = getReceipt();
            receipt.VerifyDate__c = Date.today();
            error = saveAndGetError(receipt);
        }
        Test.stopTest();

        Assert.isNull(error, 'User with BypassPostingPeriodCheck must be able to set Verify Date in a closed period');
        Assert.areEqual(Date.today(), getReceipt().VerifyDate__c);
    }
}