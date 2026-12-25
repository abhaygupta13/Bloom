@istest
public class BrokerRegistrationExpiryBatchTest {
    @TestSetup
    static void setup() {
        PushNotificationTemplate__c suspendedTemplate =
            new PushNotificationTemplate__c(
                Name = 'Account Suspended',
                Title__c = 'Account Suspended',
                Body__c = 'Your account has been suspended',
                NotificationType__c = 'Test',
                SenderBloomPartnersID__c = 'BP001'
            );
        insert suspendedTemplate;
        
        
        PushNotificationTemplate__c tradeExpiryTemplate =
            new PushNotificationTemplate__c(
                Name = 'Trade License Expiry',
                Title__c = 'Trade License Expiry',
                Body__c = 'Your account has been terminated',
                NotificationType__c = 'Test',
                SenderBloomPartnersID__c = 'BP001'
            );
        insert tradeExpiryTemplate;
        
        PushNotificationTemplate__c tradeExpiredTemplate =
            new PushNotificationTemplate__c(
                Name = 'Trade License Expired',
                Title__c = 'Trade License Expired',
                Body__c = 'Your account has been terminated',
                NotificationType__c = 'Test',
                SenderBloomPartnersID__c = 'BP001'
            );
        insert tradeExpiredTemplate;
        
        ServiceCatalog__c serviceCatalog = new ServiceCatalog__c(
            Name = 'Broker Agreement Renewal',
            RecordTypeDevName__c = 'BrokerAgreementRenewal',
            Type__c = 'Service Request',
            Category__c = 'Broker Service Request',
            SubCategory__c = 'Broker Agreement Renewal'
        );
        insert serviceCatalog;
        
        Loop__DDP__c testTemplate = new Loop__DDP__c(
            Name = 'Test Template'
        );
        insert testTemplate;
        
        Loop__DDP_Integration_Option__c testDeliveryOption =
            new Loop__DDP_Integration_Option__c(
                Name = 'Test Delivery Option',
                Loop__DDP__c = testTemplate.Id
            );
        insert testDeliveryOption;
        
        DocumentType__c docTypeRec = new DocumentType__c(
            ObjectType__c = 'Case',
            Type__c = 'Broker Agreement',
            DeliveryOption__c = testDeliveryOption.Id,
            DocGenPackage__c = testTemplate.Id,
            IsDocgen__c = true,
            DigitalSignature__c = true,
            Active__c = true
        );
        insert docTypeRec;
    }
    
    @istest
    public static void testmethod1(){
        Date today = Date.today();
        Date thirtyDaysFromToday = today.addDays(30);
        Id AccountRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Broker_Agency').getRecordTypeId();
        Account tempAcc=new Account(
            RecordTypeId=AccountRecordTypeId,
            Name= 'test',
            Broker_Registration_Expiry_Date__c = thirtyDaysFromToday
            
        );
        insert tempAcc;
        Id BrokerContactRecTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Broker').getRecordTypeId();
        Contact tempContact =new Contact(
            LastName='test',
            AccountId=tempAcc.id,
            Email='test@gmail.com',
            RecordTypeId = BrokerContactRecTypeId, 
            BrokerType__c ='Agency Admin'
        );
        insert tempContact;
        
        Test.startTest();
        Database.executeBatch(new BrokerRegistrationExpiryBatch());
        Test.stopTest();
    }
    
    @istest
    public static void testmethod2(){
        
        
        BrokerApplication__c bApp = new BrokerApplication__c(Name = 'Test Application');
        Insert bApp;
        
        Date today = Date.today();
        //Date thirtyDaysFromToday = today.addDays(30);
        Id AccountRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Broker_Agency').getRecordTypeId();
        Account tempAcc=new Account(
            RecordTypeId=AccountRecordTypeId,
            Name= 'test',
            Trade_License_Expiry_Date__c = today,
            Broker_Application__c = bApp.Id
        );
        insert tempAcc;
        Id BrokerContactRecTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Broker').getRecordTypeId();
        Contact tempContact =new Contact(
            LastName='test',
            AccountId=tempAcc.id,
            Email='test@gmail.com',
            RecordTypeId = BrokerContactRecTypeId, 
            BrokerType__c ='Agency Admin',
            BrokerContactRole__c = 'SuperAdmin'
        );
        insert tempContact;
        
        Test.startTest();
        Database.executeBatch(new BrokerRegistrationExpiryBatch());
        Test.stopTest();
    }
    
    @istest
    public static void testmethod3(){
        
        BrokerApplication__c bApp = new BrokerApplication__c(Name = 'Test Application');
        Insert bApp;
        
        Date today = Date.today();
        //Date thirtyDaysFromToday = today.addDays(30);
        Id AccountRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Broker_Agency').getRecordTypeId();
        Account tempAcc=new Account(
            RecordTypeId=AccountRecordTypeId,
            Name= 'test',
            Trade_License_Expiry_Date__c = today.addDays(30),
            AgreementExpiryDate__c = today.addDays(15),
            Broker_Application__c = bApp.Id
        );
        insert tempAcc;
        Id BrokerContactRecTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Broker').getRecordTypeId();
        Contact tempContact =new Contact(
            LastName='test',
            AccountId=tempAcc.id,
            Email='test@gmail.com',
            RecordTypeId = BrokerContactRecTypeId, 
            BrokerType__c ='Agency Admin',
            BrokerContactRole__c = 'SuperAdmin'
        );
        insert tempContact;
        
        Test.startTest();
        Database.executeBatch(new BrokerRegistrationExpiryBatch());
        Test.stopTest();
    }
        @istest
    public static void testmethod4(){
        
        BrokerApplication__c bApp = new BrokerApplication__c(Name = 'Test Application');
        Insert bApp;
        
        Date today = Date.today();
        //Date thirtyDaysFromToday = today.addDays(30);
        Id AccountRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Broker_Agency').getRecordTypeId();
        Account tempAcc=new Account(
            RecordTypeId=AccountRecordTypeId,
            Name= 'test',
            CommercialLicenseExpiryDate__c = today,
            Broker_Application__c = bApp.Id
        );
        insert tempAcc;
        Id BrokerContactRecTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Broker').getRecordTypeId();
        Contact tempContact =new Contact(
            LastName='test',
            AccountId=tempAcc.id,
            Email='test@gmail.com',
            RecordTypeId = BrokerContactRecTypeId, 
            BrokerType__c ='Agency Admin',
            BrokerContactRole__c = 'SuperAdmin'
        );
        insert tempContact;
        
        Test.startTest();
        Database.executeBatch(new BrokerRegistrationExpiryBatch());
        Test.stopTest();
    }
}