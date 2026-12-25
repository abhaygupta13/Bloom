@isTest
public class User_ServiceTest {

    @TestSetup
    static void setupData() {
        Account account = BCAPP_TestDataFactory.createAccount('Primary Account');
        insert account;

        Contact contact = BCAPP_TestDataFactory.createContact(account.Id, 'primary@example.com');
        insert contact;

        User__c activeUser = BCAPP_TestDataFactory.createUser('Azure-Primary-1');
        activeUser.User_Account__c = account.Id;
        activeUser.Email__c = 'primary-user@example.com';
        activeUser.Contact__c = contact.Id;
        insert activeUser;

        User__c secondaryUser = BCAPP_TestDataFactory.createUser('Azure-Primary-2');
        secondaryUser.User_Account__c = account.Id;
        secondaryUser.Email__c = 'secondary-user@example.com';
        secondaryUser.Contact__c = contact.Id;
        insert secondaryUser;
    }

    @isTest
    static void testQueryHelpers() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Primary Account' LIMIT 1];
        Contact contact = [SELECT Id FROM Contact WHERE AccountId = :account.Id LIMIT 1];
        User_Service service = User_Service.getInstance();

        // The two users created in setup. Inserting the Contact may also auto-create an Azure user
        // (ContactTriggerHelper.createAzureUser) on the same Account/Contact, so assert on these
        // two records and on the filters rather than on exact counts.
        Set<Id> seededUserIds = new Map<Id, User__c>([
            SELECT Id FROM User__c
            WHERE Email__c IN ('primary-user@example.com', 'secondary-user@example.com')
        ]).keySet();
        System.assertEquals(2, seededUserIds.size(), 'Setup should create the two test users.');

        Test.startTest();
        List<User__c> azureUsers = service.getUsersByAzure(account.Id);
        List<User__c> emailUsers = service.getUsersByEmail('primary-user@example.com');
        List<User__c> accountUsers = service.getUsersByAccountId(new Set<Id>{account.Id});
        List<User__c> contactUsers = service.getUsersByContactIds(new Set<Id>{contact.Id});
        Test.stopTest();

        System.assert(new Map<Id, User__c>(azureUsers).keySet().containsAll(seededUserIds), 'Expected both users to be returned for the account.');
        for (User__c u : azureUsers) {
            System.assertEquals(account.Id, u.User_Account__c, 'Only users of the account should be returned.');
        }

        System.assertEquals(1, emailUsers.size(), 'Email filter should return a single user.');

        System.assert(new Map<Id, User__c>(accountUsers).keySet().containsAll(seededUserIds), 'Account filter should return both users.');
        for (User__c u : accountUsers) {
            System.assertEquals(account.Id, u.User_Account__c, 'Only users of the account should be returned.');
        }

        System.assert(new Map<Id, User__c>(contactUsers).keySet().containsAll(seededUserIds), 'Contact filter should return both users attached to the contact.');
        for (User__c u : contactUsers) {
            System.assertEquals(contact.Id, u.Contact__c, 'Only users of the contact should be returned.');
        }
    }

    @isTest
    static void testCreateAndUpdateUser() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Primary Account' LIMIT 1];
        Contact contact = [SELECT Id FROM Contact WHERE AccountId = :account.Id LIMIT 1];
        User_Service service = User_Service.getInstance();

        User__c transientUser = BCAPP_TestDataFactory.createUser('Azure-New-User');
        transientUser.User_Account__c = account.Id;
        transientUser.Email__c = 'new-user@example.com';
        transientUser.Contact__c = contact.Id;

        Test.startTest();
        service.createUser(transientUser);
        transientUser.Mobile_Number__c = '971500000000';
        service.updateUser(transientUser);
        Test.stopTest();

        User__c persisted = [SELECT Mobile_Number__c FROM User__c WHERE Id = :transientUser.Id];
        System.assertEquals('971500000000', persisted.Mobile_Number__c, 'Mobile number should be updated through the service.');
    }
}