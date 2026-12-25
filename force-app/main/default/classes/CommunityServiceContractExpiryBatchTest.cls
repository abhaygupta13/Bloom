@IsTest
private class CommunityServiceContractExpiryBatchTest {

    @TestSetup
    static void setupTestData() {

        Date todayDate = Date.today();

        List<CommunityServiceContract__c> contracts =
            new List<CommunityServiceContract__c>();

        // BFM contract - reminder date will be today
        contracts.add(new CommunityServiceContract__c(
            ValidTo__c = todayDate.addDays(30),
            Notification__c = 30,
            ResponsibleTeam__c = 'BFM',
            Status__c = 'Valid'
        ));

        // BAM contract - reminder date will be today
        contracts.add(new CommunityServiceContract__c(
            ValidTo__c = todayDate.addDays(45),
            Notification__c = 45,
            ResponsibleTeam__c = 'BAM',
            Status__c = 'Valid'
        ));

        // Contract already reminded for the same expiry date
        contracts.add(new CommunityServiceContract__c(
            ValidTo__c = todayDate.addDays(60),
            Notification__c = 60,
            ResponsibleTeam__c = 'BFM',
            Status__c = 'Valid',
            LastReminderExpiryDate__c = todayDate.addDays(60)
        ));

        insert contracts;
    }

    @IsTest
    static void testCommunityServiceContractExpiryBatch() {

        Test.startTest();

        Database.executeBatch(
            new CommunityServiceContractExpiryBatch(),
            200
        );

        Test.stopTest();

        List<CommunityServiceContract__c> updatedContracts = [
            SELECT Id, ResponsibleTeam__c, ValidTo__c,
                   ReminderDate__c, LastReminderExpiryDate__c
            FROM CommunityServiceContract__c
            WHERE ResponsibleTeam__c IN ('BFM', 'BAM')
            AND Status__c = 'Valid'
        ];

        System.assertEquals(3, updatedContracts.size(),
            'Three test contracts should exist.');

        for (CommunityServiceContract__c contract : updatedContracts) {

            System.assertEquals(
                Date.today(),
                contract.ReminderDate__c,
                'Reminder date should be today.'
            );

            if (contract.ValidTo__c == Date.today().addDays(30)) {
                System.assertEquals(
                    contract.ValidTo__c,
                    contract.LastReminderExpiryDate__c,
                    'BFM reminder expiry date should be updated.'
                );
            }

            if (contract.ValidTo__c == Date.today().addDays(45)) {
                System.assertEquals(
                    contract.ValidTo__c,
                    contract.LastReminderExpiryDate__c,
                    'BAM reminder expiry date should be updated.'
                );
            }

            if (contract.ValidTo__c == Date.today().addDays(60)) {
                System.assertEquals(
                    contract.ValidTo__c,
                    contract.LastReminderExpiryDate__c,
                    'Already reminded contract should retain its expiry date.'
                );
            }
        }
    }
}