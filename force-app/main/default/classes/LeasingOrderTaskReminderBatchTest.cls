@IsTest
private class LeasingOrderTaskReminderBatchTest {

    @testSetup
    static void setupData() {

        // User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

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
            LeaseTerminationRefundType__c = 'Normal Termination without Refund - N',
            AdminFee__c = 100,
            FitOutSecurityDeposit__c  = 300,
            EjariTawtheeqFee__c = 200,
            Status__c = 'Pending',
            LeaseType__c = 'New',
            isLeasingContractSigned__c = true,
            LeasingContractSignedDate__c = Date.today().addDays(-3)
            
        );
        insert lo;
    }

    // Orders the batch would send a reminder for
    private static Set<Id> getReminderOrderIds() {
        List<LeasingOrder__c> scope = new List<LeasingOrder__c>();
        Database.QueryLocatorIterator orders = new LeasingOrderTaskReminderBatch().start(null).iterator();
        while (orders.hasNext()) {
            scope.add((LeasingOrder__c) orders.next());
        }
        return new Map<Id, LeasingOrder__c>(LeasingOrderTaskReminderBatch.getOrdersWithoutSyncTask(scope)).keySet();
    }

    private static void setIntegrationStatus(Id orderId, String status) {
        LeasingOrderTriggerHandler.isTriggerDisabled = true;
        update new LeasingOrder__c(Id = orderId, IntegrationStatus__c = status);
        LeasingOrderTriggerHandler.isTriggerDisabled = false;
    }

    @IsTest
    static void onlyOrderNeverSentToSapGetsReminderTest() {
        Id orderId = [SELECT Id FROM LeasingOrder__c LIMIT 1].Id;

        Test.startTest();
        setIntegrationStatus(orderId, 'Success');
        Set<Id> afterSuccess = getReminderOrderIds();
        setIntegrationStatus(orderId, 'Failed');
        Set<Id> afterFailed = getReminderOrderIds();
        setIntegrationStatus(orderId, 'In Progress');
        Set<Id> afterInProgress = getReminderOrderIds();
        setIntegrationStatus(orderId, null);
        Set<Id> afterBlank = getReminderOrderIds();
        Test.stopTest();

        System.assert(!afterSuccess.contains(orderId), 'Order already synced to SAP should not get a reminder');
        System.assert(!afterFailed.contains(orderId), 'Order already sent to SAP (failed) should not get a reminder');
        System.assert(!afterInProgress.contains(orderId), 'Order being sent to SAP should not get a reminder');
        System.assert(afterBlank.contains(orderId), 'Order never sent to SAP should get a reminder');
    }

    @IsTest
    static void onlySyncTaskStopsReminderTest() {
        LeasingOrder__c lo = [SELECT Id, Name FROM LeasingOrder__c LIMIT 1];
        setIntegrationStatus(lo.Id, null);

        Test.startTest();
        Set<Id> withoutTask = getReminderOrderIds();
        insert new Task(Subject = 'SMS Sent', WhatId = lo.Id);
        Set<Id> withOtherTask = getReminderOrderIds();
        insert new Task(Subject = 'Sync leasing order :' + lo.Name, WhatId = lo.Id);
        Set<Id> withSyncTask = getReminderOrderIds();
        Test.stopTest();

        System.assert(withoutTask.contains(lo.Id), 'Order without any task should get a reminder');
        System.assert(withOtherTask.contains(lo.Id), 'Unrelated task should not stop the reminder');
        System.assert(!withSyncTask.contains(lo.Id), 'Order with the sync task should not get a reminder');
    }

    @IsTest
    static void testBatch() {

        Test.startTest();

        Database.executeBatch(
            new LeasingOrderTaskReminderBatch(),
            1
        );

        Test.stopTest();

    }

    @IsTest
    static void testScheduler() {

        String CRON_EXP = '0 0 0 1 1 ? 2099';

        Test.startTest();

        String jobId = System.schedule(
            'LeasingOrder Reminder',
            CRON_EXP,
            new LeasingOrderTaskReminderScheduler()
        );

        Test.stopTest();

        
    }

}