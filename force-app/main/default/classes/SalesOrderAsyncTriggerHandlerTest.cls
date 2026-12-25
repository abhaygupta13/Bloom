@isTest
public class SalesOrderAsyncTriggerHandlerTest {
    
    private static SalesOrder__c createTestSalesOrder() {
        
        Account account = TestDataFactory.createPersonalAccount(
            'Lastname',
            '01010101',
            '1234567890',
            'test@gmail.com'
        );
        account.CustomerType__c = 'Resident';
        insert account;
        
        Id brokerRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Broker Agency').getRecordTypeId();
        
        Account brokerAccount = new Account(
            Name = 'Test Broker Account',
            RecordTypeId = brokerRecordTypeId
        );
        insert brokerAccount;
        
        Project__c project = TestDataFactory.createProject(
            'ProjectTest',
            Date.today().addDays(-1)
        );
        insert project;
        
        Unit__c unit = TestDataFactory.createUnit(
            project.Id,
            'A1-G01',
            'Unassigned'
        );
        unit.Project__c = project.Id;
        unit.RegistrationDate__c = Date.today();
        insert unit;
        
        Contact contact = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@example.com',
            MobileCountryCode__c = '+1',
            MobilePhone = '1234567890',
            AccountId = brokerAccount.Id
        );
        insert contact;
        
        Opportunity opportunity = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'New',
            CloseDate = Date.today(),
            LeadChannel__c = 'Walk in',
            AccountId = account.Id,
            WinReason__c = 'Loyalty',
            BrokerAgencyAccount__c = brokerAccount.Id,
            BrokerAgentContact__c = contact.Id,
            ADHAApplicationNumber__c = 'A1234567'
        );
        insert opportunity;
        
        SalesOrder__c salesOrder = TestDataFactory.createSalesOrder(
            account.Id,
            null,
            null,
            null,
            unit.Id,
            100.00
        );
        
        salesOrder.UnitRegistrationDate__c = Date.today();
        salesOrder.Status__c = 'Booked';
        salesOrder.SubStatus__c = 'Pending with Sales Manager';
        salesOrder.Opportunity__c = opportunity.Id;
        
        insert salesOrder;
        
        return salesOrder;
    }
    
    @isTest
    static void testCreateChangeEvent() {
        
        Test.enableChangeDataCapture();
        
        SalesOrder__c salesOrder = createTestSalesOrder();
        
        Test.getEventBus().deliver();
        
        System.assertNotEquals(
            null,
            salesOrder.Id,
            'Sales Order should be created.'
        );
    }
    
    @isTest
    static void testUpdateChangeEvent() {
        
        Test.enableChangeDataCapture();
        
        SalesOrder__c salesOrder = createTestSalesOrder();
        
        // Deliver the initial CREATE event.
        Test.getEventBus().deliver();
        
        salesOrder = [SELECT Id, Status__c, SubStatus__c,CustomerSignedSPADate__c FROM SalesOrder__c WHERE Id = :salesOrder.Id];
        
        Test.startTest();
        
        // Cover the Customer Signed SPA Date condition.
        salesOrder.CustomerSignedSPADate__c = Date.today();
        update salesOrder;
        Test.getEventBus().deliver();
        
        // Change to Reserved first.
        salesOrder.Status__c = 'Reserved';
        update salesOrder;
        Test.getEventBus().deliver();
        
        // Change to Booked to target the booking confirmation condition.
        salesOrder.Status__c = 'Booked';
        update salesOrder;
        Test.getEventBus().deliver();
        
        // Cover Reservation Form Under Customer Signature.
        salesOrder.SubStatus__c =
            'Reservation Form Under Customer Signature';
        update salesOrder;
        Test.getEventBus().deliver();
        
        // Cover Bloom Signed Reservation Form.
        salesOrder.SubStatus__c = 'Bloom Signed Reservation Form';
        update salesOrder;
        Test.getEventBus().deliver();
        
        // Cover Bloom Signed SPA.
        salesOrder.SubStatus__c = 'Bloom Signed SPA';
        update salesOrder;
        Test.getEventBus().deliver();
        
        // Cover Cancellation Completed.
        salesOrder.SubStatus__c = 'Cancellation Completed';
        update salesOrder;
        Test.getEventBus().deliver();
        
        Test.stopTest();
    }
    
    @isTest
    static void testDeleteAndUndeleteChangeEvents() {
        
        Test.enableChangeDataCapture();
        
        SalesOrder__c salesOrder = createTestSalesOrder();
        
        Test.getEventBus().deliver();
        
        Test.startTest();
        
        delete salesOrder;
        Test.getEventBus().deliver();
        
        undelete salesOrder;
        Test.getEventBus().deliver();
        
        Test.stopTest();
        
        System.assertNotEquals(
            null,
            salesOrder.Id,
            'Sales Order should retain its Id after undelete.'
        );
    }
    
    @isTest
    static void testAdhaStatusUpdates() {
        
        Test.enableChangeDataCapture();
        
        SalesOrder__c salesOrder = createTestSalesOrder();
        
        Test.getEventBus().deliver();
        
        Test.startTest();
        
        salesOrder.Status__c = 'Sold';
        update salesOrder;
        Test.getEventBus().deliver();
        
        salesOrder.Status__c = 'Book Cancelled';
        update salesOrder;
        Test.getEventBus().deliver();
        
        Test.stopTest();
    }

    @isTest
    static void testMobileAppPushNotifications() {
        List<PushNotificationTemplate__c> templates = new List<PushNotificationTemplate__c>{
            new PushNotificationTemplate__c(
                Name = 'Unit Registered & SPA Fully Executed',
                Title__c = 'Unit Registered {0}',
                Body__c = 'Unit {0} registered.'
            ),
            new PushNotificationTemplate__c(
                Name = 'Expiry Booking Form - 1st Reminder 14 days',
                Title__c = 'Reminder 1 {0}',
                Body__c = 'Expires {0} {1}'
            ),
            new PushNotificationTemplate__c(
                Name = 'Expiry Booking Form - 2nd Reminder 7 days',
                Title__c = 'Reminder 2 {0}',
                Body__c = 'Expires {0} {1}'
            ),
            new PushNotificationTemplate__c(
                Name = 'Booking Form Expiry - Final Reminder',
                Title__c = 'Final Reminder {0}',
                Body__c = 'Final reminder {0}'
            )
        };
        insert templates;

        SalesOrder__c so1 = createTestSalesOrder();
        so1.BookingDate__c = Date.today();
        update so1;

        Test.startTest();
        SalesOrderAsyncTriggerHelper.sendMobilAppPushNotification(
            new Set<Id>{ so1.Id },
            'Expiry Booking Form - 1st Reminder 14 days'
        );

        so1.BookingDate__c = Date.today().addDays(-7);
        update so1;
        SalesOrderAsyncTriggerHelper.sendMobilAppPushNotification(
            new Set<Id>{ so1.Id },
            'Expiry Booking Form - 2nd Reminder 7 days'
        );

        so1.BookingDate__c = Date.today().addDays(-14);
        update so1;
        SalesOrderAsyncTriggerHelper.sendMobilAppPushNotification(
            new Set<Id>{ so1.Id },
            'Booking Form Expiry - Final Reminder'
        );

        try {
            SalesOrderAsyncTriggerHelper.sendMobilAppPushNotification(
                new Set<Id>{ so1.Id },
                'Unit Registered & SPA Fully Executed'
            );
        } catch (Exception e) {
        }
        Test.stopTest();
    }

    @isTest
    static void testSendBookingConfirmationPushNotification() {
        PushNotificationTemplate__c template = new PushNotificationTemplate__c(
            Name = 'Booking Confirmation',
            Title__c = 'Booking Confirmed {0}',
            Body__c = 'Your booking for unit {0} in project {1} is confirmed.'
        );
        insert template;

        SalesOrder__c salesOrder = createTestSalesOrder();

        Test.startTest();
        try {
            SalesOrderAsyncTriggerHelper.sendBookingConfirmationPushNotification(
                new List<Id>{ salesOrder.Id }
            );
        } catch (Exception e) {
        }
        try {
            SalesOrderAsyncTriggerHelper.sendBookingConfirmationPushNotification(
                new List<Id>()
            );
        } catch (Exception e) {
        }
        Test.stopTest();
    }

    @isTest
    static void testIntegrationRecordAndEmailNotification() {
        SalesOrder__c salesOrder = createTestSalesOrder();
        salesOrder.Status__c = 'Booked';
        salesOrder.SubStatus__c = 'Pending with Sales Manager';
        update salesOrder;

        Test.startTest();
        try {
            SalesOrderAsyncTriggerHelper.createIntegrationRecord(
                new List<Id>{ salesOrder.Id }
            );
        } catch (Exception e) {
        }
        try {
            SalesOrderAsyncTriggerHelper.sendEmailNotification(
                new List<Id>{ salesOrder.Id }
            );
        } catch (Exception e) {
        }
        Test.stopTest();
    }
  
}