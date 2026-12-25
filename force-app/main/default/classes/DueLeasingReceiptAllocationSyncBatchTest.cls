@isTest
public class DueLeasingReceiptAllocationSyncBatchTest {
    @TestSetup
    static void makeData(){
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
            // Required by validation rule Person_Account_Mailing_Address_Required
            PersonMailingStreet = 'Street 1',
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
            Amount__c = 10000,
            VerifyDate__c = Date.today()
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
                RefDocno__c = '1235',
                Amount__c = 2000
            ));
        }
        insert schedules;

        LeasingOrder__c order1 = [Select Id from LeasingOrder__c limit 1];
        LeasingReceiptAcknowledgment__c receipt1 = [Select id from LeasingReceiptAcknowledgment__c where LeasingOrder__c =: order1.Id Limit 1 ];
        PaymentPlanSchedule__c schedule = [Select Id from PaymentPlanSchedule__c where LeasingOrder__c =: order1.Id and RefDocno__c != null limit 1];

        LeasingReceiptAllocation__c allocation = new LeasingReceiptAllocation__c(
            LeasingReceiptAcknowledgment__c = receipt1.Id,
            LeasingOrder__c = order1.Id,
            PaymentPlanSchedule__c = schedule.Id,
            AmountApplied__c = 2000
         );
        insert allocation;

        

    }

    @isTest
    static void testBatch(){
        Test.startTest();
        Database.executeBatch(new DueLeasingReceiptAllocationSyncBatch());
        Test.stopTest();
    }

    // Receipt verified yesterday (failed earlier, allocation flag reset by SAP callback) and order synced with SAP
    private static LeasingReceiptAllocation__c prepareRetryData(){
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c LIMIT 1];
        LeasingOrderTriggerHandler.isTriggerDisabled = true;
        lo.IntegrationMessage__c = 'Synced';
        update lo;
        LeasingOrderTriggerHandler.isTriggerDisabled = false;

        LeasingReceiptAcknowledgment__c receipt = [SELECT Id FROM LeasingReceiptAcknowledgment__c WHERE LeasingOrder__c = :lo.Id LIMIT 1];
        LeasingRATriggerHandler.isTriggerDisabled = true;
        receipt.VerifyDate__c = Date.today().addDays(-1);
        receipt.IntegrationStatus__c = 'Failed';
        update receipt;
        LeasingRATriggerHandler.isTriggerDisabled = false;

        LeasingReceiptAllocation__c allocation = [SELECT Id, SendtoSAP__c FROM LeasingReceiptAllocation__c WHERE LeasingReceiptAcknowledgment__c = :receipt.Id LIMIT 1];
        LeasingReceiptAllocationTriggerHandler.isTriggerDisabled = true;
        allocation.SendtoSAP__c = false;
        update allocation;
        LeasingReceiptAllocationTriggerHandler.isTriggerDisabled = false;
        return allocation;
    }

    @isTest
    static void testRetryReceiptFromYesterday(){
        LeasingReceiptAllocation__c allocation = prepareRetryData();

        Test.startTest();
        Database.executeBatch(new DueLeasingReceiptAllocationSyncBatch(), 20);
        Test.stopTest();

        System.assertEquals(true, [SELECT SendtoSAP__c FROM LeasingReceiptAllocation__c WHERE Id = :allocation.Id].SendtoSAP__c,
                            'Receipt verified yesterday is retried when all its invoices are posted');
    }

    @isTest
    static void testSkipReceiptWithMissingInvoice(){
        LeasingReceiptAllocation__c allocation = prepareRetryData();
        LeasingReceiptAllocation__c existing = [SELECT LeasingReceiptAcknowledgment__c, LeasingOrder__c FROM LeasingReceiptAllocation__c WHERE Id = :allocation.Id];
        LeasingOrdersOtherCharges__c unpostedCharge = [SELECT Id FROM LeasingOrdersOtherCharges__c WHERE RefDocno__c = null LIMIT 1];

        LeasingReceiptAllocationTriggerHandler.isTriggerDisabled = true;
        insert new LeasingReceiptAllocation__c(LeasingReceiptAcknowledgment__c = existing.LeasingReceiptAcknowledgment__c,
            LeasingOrder__c = existing.LeasingOrder__c, LeasingOrderOtherCharges__c = unpostedCharge.Id, AmountApplied__c = 1000);
        LeasingReceiptAllocationTriggerHandler.isTriggerDisabled = false;

        Test.startTest();
        Database.executeBatch(new DueLeasingReceiptAllocationSyncBatch(), 20);
        Test.stopTest();

        System.assertEquals(false, [SELECT SendtoSAP__c FROM LeasingReceiptAllocation__c WHERE Id = :allocation.Id].SendtoSAP__c,
                            'Receipt with an other charge invoice not yet posted must not be sent');
    }

    @isTest
    static void testRetryDaysFromLabel(){
        System.assertEquals(Integer.valueOf(System.Label.LeasingReceiptSAPRetryDays), DueLeasingReceiptAllocationSyncBatch.getRetryDays(),
                            'Retry window comes from the custom label');
    }

    @isTest
    static void testSchedule(){
        Test.startTest();
        String jobId = System.schedule('DueLeasingReceiptAllocationSyncBatchTest', '0 0 5 * * ?', new DueLeasingReceiptAllocationSyncBatch());
        Test.stopTest();
        System.assertNotEquals(null, jobId, 'Batch can be scheduled');
    }
}