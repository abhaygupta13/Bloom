/*****************************************************************************************
Class       : LeasingReceiptAcknowledgementServiceTest
Author      : 
Description : 
Test Class  : 
Created Date: 
*****************************************************************************************/
@isTest
private class LeasingReceiptAcknowledgementServiceTest {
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
            Amount__c = 10000
        );
        insert receipt;
        
    }
    @isTest
    static void getReceiptTest(){
       LeasingReceiptAcknowledgment__c receipt = [SELECT Id,LeasingOrder__c,Amount__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];
       LeasingReceiptAcknowledgementService.getLeasingReceiptAcknowledgementByIds(new Set<Id>{receipt.Id}); 
    }

    @isTest
    static void updateLRATest(){
       LeasingReceiptAcknowledgment__c receipt = [SELECT Id,LeasingOrder__c,Amount__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];
       receipt.Amount__c = 2000;
       LeasingReceiptAcknowledgementService service = LeasingReceiptAcknowledgementService.getInstance();
       service.updateOtherCharge(receipt); 
       service.createReceiptAckIntegrationRecord('C',new Set<Id>{receipt.Id},'LEASINGRECEIPT_SAP_INTEGRATION');
       
       service.updateReceiptACknowledgementsWithoutTrigger(new List<LeasingReceiptAcknowledgment__c>{receipt});
       service.getLRAByLeasingOrderId(receipt.LeasingOrder__c);
       LeasingReceiptAcknowledgementService.getChildLeasingReceiptForIntegration(new Set<Id>{receipt.LeasingOrder__c});
    }
    
    @isTest
    static void testThirdPartyAndReversalIntegration(){
       LeasingReceiptAcknowledgment__c receipt = [SELECT Id,LeasingOrder__c,Amount__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];
       receipt.CollectionMethod__c = 'Collected under Bloom Name';
       receipt.PaymentType__c = 'Cheque';
       receipt.ChequeNumber__c = 'CHQ12345';
       receipt.ChequeDate__c = Date.today().addDays(5);
       receipt.BeingTowards__c = 'Rent Installment';
       receipt.VerifyDate__c = Date.today();
       receipt.ChequeBounced__c = true;
       receipt.ActualBounceReversalDate__c = Date.today();
       update receipt;

       LeasingReceiptAcknowledgementService service = LeasingReceiptAcknowledgementService.getInstance();
       service.createReceiptAckIntegrationRecord('C', new Set<Id>{receipt.Id}, 'LEASINGRECEIPT_SAP_INTEGRATION');

       // Test Submitted to Landlord bypass
       receipt.CollectionMethod__c = 'Submitted to Landlord';
       receipt.ChequeBounced__c = false;
       update receipt;
       service.createReceiptAckIntegrationRecord('C', new Set<Id>{receipt.Id}, 'LEASINGRECEIPT_SAP_INTEGRATION');
    }
    
    @isTest
    static void sendEmailAlertToFinanceOwnerOnDocumentUpdateTest(){
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c, LeasingOrder__r.OwnerId FROM LeasingReceiptAcknowledgment__c LIMIT 1];
    
        User owner = [SELECT Id, Email FROM User WHERE Id = :receipt.LeasingOrder__r.OwnerId];
        owner.Email = 'testowner@example.com';
        update owner;
    
        insert new Task(
            Subject = 'Finance Task - Review',
            WhatId = receipt.LeasingOrder__c,
            OwnerId = UserInfo.getUserId(),
            Status = 'Open'
        );
    
        EmailTemplate validTemplate = [SELECT Id FROM EmailTemplate WHERE IsActive = true LIMIT 1];
        OrgWideEmailAddress owa = [SELECT Id FROM OrgWideEmailAddress LIMIT 1];
    
        ContentVersion cv = new ContentVersion(Title = 'TestDoc', PathOnClient = 'Test.pdf', VersionData = Blob.valueOf('Test'), IsMajorVersion = true);
        insert cv;
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        insert new ContentDocumentLink(LinkedEntityId = receipt.Id, ContentDocumentId = conDocId, ShareType = 'V');
    
        Test.startTest();
        LeasingReceiptAcknowledgementService.sendEmailAlertToFinanceOwnerOnDocumentUpdate(new Set<Id>{receipt.Id});
        Test.stopTest();
    }
    
    // Receipt with one installment allocation (invoice posted) and one other charge allocation (invoice not posted)
    private static Map<String, SObject> createReceiptWithTwoInvoices(){
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, LeasingOrder__c FROM LeasingReceiptAcknowledgment__c LIMIT 1];
        LeasingRATriggerHandler.isTriggerDisabled = true;
        receipt.VerifyDate__c = Date.today();
        update receipt;
        LeasingRATriggerHandler.isTriggerDisabled = false;

        PaymentPlanSchedule__c pps = new PaymentPlanSchedule__c(Name = 'Schedule 1', LeasingOrder__c = receipt.LeasingOrder__c,
                                                                RefDocno__c = 'PPS-INV-1', Amount__c = 2000);
        insert pps;
        LeasingOrdersOtherCharges__c oc = new LeasingOrdersOtherCharges__c(LeasingOrder__c = receipt.LeasingOrder__c, Type__c = 'Admin Fee',
                                                                           ChargeAmount__c = 1000, VATAmount__c = 5, isVATApplied__c = true);
        insert oc;

        LeasingReceiptAllocationTriggerHandler.isTriggerDisabled = true;
        LeasingReceiptAllocation__c ppsAllocation = new LeasingReceiptAllocation__c(LeasingReceiptAcknowledgment__c = receipt.Id,
            LeasingOrder__c = receipt.LeasingOrder__c, PaymentPlanSchedule__c = pps.Id, AmountApplied__c = 2000);
        LeasingReceiptAllocation__c ocAllocation = new LeasingReceiptAllocation__c(LeasingReceiptAcknowledgment__c = receipt.Id,
            LeasingOrder__c = receipt.LeasingOrder__c, LeasingOrderOtherCharges__c = oc.Id, AmountApplied__c = 1000);
        insert new List<LeasingReceiptAllocation__c>{ppsAllocation, ocAllocation};
        LeasingReceiptAllocationTriggerHandler.isTriggerDisabled = false;

        return new Map<String, SObject>{'receipt' => receipt, 'pps' => pps, 'oc' => oc, 'ocAllocation' => ocAllocation};
    }

    @isTest
    static void receiptReadyOnlyWhenAllInvoicesPostedTest(){
        Map<String, SObject> data = createReceiptWithTwoInvoices();
        Id receiptId = data.get('receipt').Id;
        LeasingOrdersOtherCharges__c oc = (LeasingOrdersOtherCharges__c) data.get('oc');
        LeasingReceiptAcknowledgementService service = LeasingReceiptAcknowledgementService.getInstance();

        Test.startTest();
        Boolean readyWithMissingInvoice = service.getReceiptIdsWithAllInvoicesPosted(new Set<Id>{receiptId}).contains(receiptId);

        LeasingOtherChargesTriggerHandler.isTriggerDisabled = true;
        oc.RefDocno__c = 'OC-INV-1';
        update oc;
        LeasingOtherChargesTriggerHandler.isTriggerDisabled = false;
        Boolean readyWithAllInvoices = service.getReceiptIdsWithAllInvoicesPosted(new Set<Id>{receiptId}).contains(receiptId);
        Test.stopTest();

        System.assertEquals(false, readyWithMissingInvoice, 'Receipt must wait while the other charge invoice is not posted');
        System.assertEquals(true, readyWithAllInvoices, 'Receipt is ready once every invoice is posted');
        System.assertEquals(0, service.getReceiptIdsWithAllInvoicesPosted(new Set<Id>()).size(), 'Empty input returns empty set');
    }

    @isTest
    static void reversedAllocationIgnoredTest(){
        Map<String, SObject> data = createReceiptWithTwoInvoices();
        Id receiptId = data.get('receipt').Id;
        LeasingReceiptAllocation__c ocAllocation = (LeasingReceiptAllocation__c) data.get('ocAllocation');

        Test.startTest();
        LeasingReceiptAllocationTriggerHandler.isTriggerDisabled = true;
        ocAllocation.ReversalDate__c = Date.today();
        update ocAllocation;
        LeasingReceiptAllocationTriggerHandler.isTriggerDisabled = false;
        Set<Id> readyIds = LeasingReceiptAcknowledgementService.getInstance().getReceiptIdsWithAllInvoicesPosted(new Set<Id>{receiptId});
        Test.stopTest();

        System.assert(readyIds.contains(receiptId), 'A reversed allocation must not hold the receipt');
    }

    @isTest
    static void installmentPostedFirstHoldsReceiptTest(){
        Map<String, SObject> data = createReceiptWithTwoInvoices();
        Id receiptId = data.get('receipt').Id;

        Test.startTest();
        // Installment invoice already posted, other charge invoice not posted: receipt must not be sent
        LeasingReceiptAcknowledgementService.releaseReceiptsAfterInvoicePosting(new Set<Id>{data.get('pps').Id});
        Test.stopTest();

        LeasingReceiptAcknowledgment__c receipt = [SELECT SendtoSAP__c FROM LeasingReceiptAcknowledgment__c WHERE Id = :receiptId];
        System.assertEquals(false, receipt.SendtoSAP__c, 'Receipt must wait for the other charge invoice');
    }

    @isTest
    static void otherChargePostedLastReleasesReceiptTest(){
        Map<String, SObject> data = createReceiptWithTwoInvoices();
        Id receiptId = data.get('receipt').Id;
        LeasingOrdersOtherCharges__c oc = (LeasingOrdersOtherCharges__c) data.get('oc');

        Test.startTest();
        // SAP callback on the other charge invoice: status Success + invoice number (LeasingOtherChargesTriggerHelper.afterFieldUpdates)
        oc.IntegrationStatus__c = 'Success';
        oc.SendToSAP__c = false;
        oc.RefDocno__c = 'OC-INV-1';
        update oc;
        Test.stopTest();

        LeasingReceiptAcknowledgment__c receipt = [SELECT SendtoSAP__c FROM LeasingReceiptAcknowledgment__c WHERE Id = :receiptId];
        System.assertEquals(true, receipt.SendtoSAP__c, 'Receipt is sent when the last invoice is posted');
    }

     @isTest
     static void TestDuplicateReceipt(){
        LeasingReceiptAcknowledgment__c receipt = [SELECT Id, ReferenceNumber__c, ChequeNumber__c, BankName__c, LeasingOrder__c, SAPReversalDocumentNumber__c  FROM LeasingReceiptAcknowledgment__c LIMIT 1];
    	
        receipt.ReferenceNumber__c = '1234';
        receipt.ChequeNumber__c = 'CHQ001';
        receipt.BankName__c = 'Bank of Sharjah';
        Test.startTest();
        LeasingReceiptAcknowledgementService.getDuplicateReceipt(receipt);
        
        receipt.BankName__c = null;
        LeasingReceiptAcknowledgementService.getDuplicateReceipt(receipt);
        Test.stopTest();
    }
}