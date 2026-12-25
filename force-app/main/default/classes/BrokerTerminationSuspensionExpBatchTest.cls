@isTest
private class BrokerTerminationSuspensionExpBatchTest {
    
    @testSetup
    static void createTestData() {
        
        Account acc = new Account(
            Name = 'Test Broker Account'
        );
        insert acc;
        
        PushNotificationTemplate__c nationalIDExpiredTemplate =
            new PushNotificationTemplate__c(
                Name = 'National ID Expired',
                Title__c = 'National ID Expired',
                Body__c = 'Your National ID has been Expired',
                NotificationType__c = 'Test',
                SenderBloomPartnersID__c = 'BP001'
            );
        insert nationalIDExpiredTemplate;
        
        
        PushNotificationTemplate__c nationalIDExpiryTemplate =
            new PushNotificationTemplate__c(
                Name = 'National ID Expiry',
                Title__c = 'National ID Expiry',
                Body__c = 'Your National ID has been Expiry in 10 days',
                NotificationType__c = 'Test',
                SenderBloomPartnersID__c = 'BP001'
            );
        insert nationalIDExpiryTemplate;
    }
    
    
    @isTest
    static void testBatchExecution() {
        
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Broker Account' LIMIT 1];
        Id brokerRtId = Schema.SObjectType.Contact.getRecordTypeInfosByName().get('Broker').getRecordTypeId();
        Date currentDate = System.today();
        List<Contact> contactList = new List<Contact>();
        
        contactList.add(new Contact(
            FirstName = 'Test',
            LastName = 'Broker1',
            Email = 'broker1@test.com',
            AccountId = acc.Id,
            RecordTypeId = brokerRtId,
            EID_Expiry_Date__c = currentDate,
            PassportExpiryDate__c = currentDate.addDays(30),
            IsSuspended__c = false,
            IsActive__c = true
        ));
        
            contactList.add(new Contact(
            FirstName = 'EID',
            LastName = 'Expiry15',
            Email = 'eid15@test.com',
            AccountId = acc.Id,
            RecordTypeId = brokerRtId,
            EID_Expiry_Date__c = currentDate.addDays(15),
            IsSuspended__c = false,
            IsActive__c = true
        ));
        
        contactList.add(new Contact(
            FirstName = 'EID',
            LastName = 'Expiry30',
            Email = 'eid30@test.com',
            AccountId = acc.Id,
            RecordTypeId = brokerRtId,
            EID_Expiry_Date__c = currentDate.addDays(30),
            IsSuspended__c = false,
            IsActive__c = true
        ));
        
        contactList.add(new Contact(
            FirstName = 'Passport',
            LastName = 'Expiry',
            Email = 'passport@test.com',
            AccountId = acc.Id,
            RecordTypeId = brokerRtId,
            PassportExpiryDate__c = currentDate,
            BrokerContactRole__c = 'Admin',
            IsSuspended__c = false,
            IsActive__c = true
        ));
        
        
        contactList.add(new Contact(
            FirstName = 'BRN',
            LastName = 'RERAExpiry',
            Email = 'brn@test.com',
            AccountId = acc.Id,
            RecordTypeId = brokerRtId,
            BRN_RERA_Expiry_Date__c = currentDate,
            IsSuspended__c = false,
            IsActive__c = true
        ));
        
        
        contactList.add(new Contact(
            FirstName = 'Existing',
            LastName = 'Suspension',
            Email = 'existing@test.com',
            AccountId = acc.Id,
            RecordTypeId = brokerRtId,
            SuspensionStartDate__c = currentDate.addDays(-5),
            SuspensionEndDate__c = null,
            IsSuspended__c = false,
            IsActive__c = true
        ));
        
        
        insert contactList;
        
        Test.startTest();
        Database.executeBatch(new BrokerTerminationSuspensionExpiryBatch(),200);
        Test.stopTest();
        
        
        Contact result = [SELECT IsSuspended__c,SuspensionStartDate__c FROM Contact WHERE Id = :contactList[0].Id];
        
        System.assertEquals( true,result.IsSuspended__c,'Broker1 should be suspended');
        System.assertNotEquals(null,result.SuspensionStartDate__c,'Broker1 should have suspension start date' );
        
        Contact eid15Result = [SELECT Id,EID_Expiry_Date__c FROM Contact WHERE Id = :contactList[1].Id];
        System.assertEquals(currentDate.addDays(15), eid15Result.EID_Expiry_Date__c, 'EID 15-day scenario should be processed');
        
        Contact eid30Result = [SELECT Id,EID_Expiry_Date__c FROM Contact WHERE Id = :contactList[2].Id];
        System.assertEquals(currentDate.addDays(30),eid30Result.EID_Expiry_Date__c,'EID 30-day scenario should be processed');
        
        Contact passportResult = [SELECT IsSuspended__c,SuspensionStartDate__c FROM Contact WHERE Id = :contactList[3].Id];
        System.assertEquals(true,passportResult.IsSuspended__c,'Passport expired contact should be suspended');
        System.assertEquals(currentDate,passportResult.SuspensionStartDate__c,'Passport expiry should set suspension start date');
        
        Contact brnResult = [SELECT IsSuspended__c,SuspensionStartDate__c FROM Contact WHERE Id = :contactList[4].Id];
        System.assertEquals(true,brnResult.IsSuspended__c,'BRN/RERA expired contact should be suspended');
        System.assertEquals(currentDate,brnResult.SuspensionStartDate__c,'BRN/RERA expiry should set suspension start date');
        
        Contact noEndDateResult = [SELECT IsSuspended__c FROM Contact WHERE Id = :contactList[5].Id];
        System.assertEquals(true,noEndDateResult.IsSuspended__c,'Contact with no suspension end date should be suspended');
    }
    
    
    @isTest
    static void testAutoReactivate() {
        
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Broker Account'LIMIT 1];
        
        Id brokerRtId = Schema.SObjectType.Contact.getRecordTypeInfosByName().get('Broker').getRecordTypeId();
        
        Contact broker = new Contact(
            FirstName = 'Test',
            LastName = 'Broker2',
            Email = 'broker2@test.com',
            AccountId = acc.Id,
            RecordTypeId = brokerRtId,
            IsSuspended__c = true,
            IsActive__c = false,
            SuspensionStartDate__c = System.today().addDays(-5),
            SuspensionEndDate__c = System.today(),
            EID_Expiry_Date__c = System.today().addDays(10),
            PassportExpiryDate__c = System.today().addDays(10)
        );
        
        insert broker;
        
        Test.startTest();
        Database.executeBatch(new BrokerTerminationSuspensionExpiryBatch(),200);
        Test.stopTest();
        
        Contact result = [SELECT IsSuspended__c,IsActive__c FROM Contact WHERE Id = :broker.Id];
        System.assertEquals(false,result.IsSuspended__c,'Broker should be unsuspended');
        System.assertEquals(true,result.IsActive__c,'Broker should be active');
    }
}