/*****************************************************************************************
Class       : LeasingSOAPDFHandlerTest
Author      : 
Description : 
Test Class  : 
Created Date: 
*****************************************************************************************/
@isTest
private class LeasingSOAPDFHandlerTest {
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
            PersonMailingStreet = 'Test Street',
            PersonMailingCity = 'Dubai',
            PersonMailingState = 'Dubai',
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
        
        Unit__c unitRec = new Unit__c(Name='TestU', LeasingAnnualRent__c=10000, SAP_Unit_Number__c='C4-2-107',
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
            Project__c = objProject.Id,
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
            SAPDocumentNumber__c = '1234'
        );
        insert receipt;

        List<LeasingOrdersOtherCharges__c> chargesList = new List<LeasingOrdersOtherCharges__c>();
        for(Integer i=1; i<=2; i++){
            chargesList.add(new LeasingOrdersOtherCharges__c(
                LeasingOrder__c = lo.Id,
                Type__c = 'Admin Fee',
                ChargeAmount__c = 100 * i,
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
                Amount__c = 1000,
                PaymentStartDate__c = System.today(),
                RefDocno__c = 'REF-' + i,
                PaymentStatus__c = 'Un Paid'
            ));
        }
        insert schedules;
        
    }
    @isTest
    static void genrateSOATest(){
        LeasingOrder__c order = [Select Id from LeasingOrder__c Limit 1];
        
        Test.startTest();
        PageReference pageRef = Page.LeasingOrderSOAPDF;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('PDC', 'true');
        ApexPages.currentPage().getParameters().put('Security', 'false');
        ApexPages.currentPage().getParameters().put('id', order.Id);
        ApexPages.currentPage().getParameters().put('Details', 'false');
        LeasingSOAPDFHandler ctrl = new LeasingSOAPDFHandler();
        LeasingSOAPDFHandler.generateAndAttachPdf(order.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateAndAttachPdfSOA_FULL(){
        LeasingOrder__c order = [Select Id from LeasingOrder__c Limit 1];
        LeasingSOAPDFHandler.generateAndAttachPdfSOA_FULL(order.Id, false, false, false);

        Test.startTest();
        PageReference pageRef = Page.LeasingOrderSOAPDF;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('PDC', 'true');
        ApexPages.currentPage().getParameters().put('Security', 'false');
        ApexPages.currentPage().getParameters().put('id', order.Id);
        ApexPages.currentPage().getParameters().put('Details', 'false');
        LeasingSOAPDFHandler ctrl = new LeasingSOAPDFHandler();
        Test.stopTest();
    }
    @isTest
    static void testWithSecurityTrue(){
        LeasingOrder__c order = [Select Id from LeasingOrder__c Limit 1];
        
        Test.startTest();
        PageReference pageRef = Page.LeasingOrderSOAPDF;
        Test.setCurrentPage(pageRef);
        
        ApexPages.currentPage().getParameters().put('id', order.Id);
        ApexPages.currentPage().getParameters().put('PDC', 'false');
        ApexPages.currentPage().getParameters().put('Security', 'true');
        ApexPages.currentPage().getParameters().put('Details', 'false');
        
        LeasingSOAPDFHandler ctrl = new LeasingSOAPDFHandler();
        Test.stopTest();
    }

    @isTest
    static void testGenerateSOASAPPDF(){
        LeasingOrder__c order = [Select Id from LeasingOrder__c Limit 1];
        Date statementDate = Date.today();
        Test.startTest();
        LeasingSOAPDFHandler.generateSOA_SAP_PDF(order.Id,statementDate );
        Test.stopTest();
    }
}