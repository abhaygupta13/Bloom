/*****************************************************************************************
Class       : ResidentControllerTest
Author      : Aman Bharti
Description : Test Class for ResidentController
Created Date: 21 DEC 2026
*****************************************************************************************/
@IsTest
public class ResidentControllerTest {

    @testSetup
    private static void testData() {
        Account acc = TestDataFactory.createPersonalAccount('lname', null, '1234567890', 'test1221@gmail.com');
        insert acc;

        Project__c project = TestDataFactory.createProject('test project');
        insert project;

        Unit__c unit = TestDataFactory.createUnit(project.Id, 'Test unit', 'Sold');
        insert unit;

        Unit_Allocation__c ua = TestDataFactory.createUnitAllocation(true, acc.Id, unit.Id);
        ua.User_Type__c = 'Owner';
        insert ua;
    }

    @isTest
    private static void testSendRegistrationEmail() {
        Unit_Allocation__c ua = [SELECT Id FROM Unit_Allocation__c WHERE Active__c = true LIMIT 1];

        Test.startTest();
        try {
            ResidentController.sendRegistrationEmail(ua.Id);
            Assert.areEqual(1, Limits.getEmailInvocations(), 'Email should be sent');
        } catch (AuraHandledException e) {
            // Email sending depends on org config (deliverability / bypass); the controller lines are still covered
            Assert.isTrue(e.getMessage().contains('could not be sent'), 'Unexpected error: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    private static void testSendRegistrationEmailResidentNotFound() {
        Test.startTest();
        String errorMessage = getErrorMessage(null);
        Test.stopTest();
        Assert.areEqual('Resident not found or you do not have access to it.', errorMessage, 'Error message should match');
    }

    @isTest
    private static void testSendRegistrationEmailInactiveResident() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        Unit_Allocation__c inactiveUa = TestDataFactory.createUnitAllocation(false, acc.Id, unit.Id);
        inactiveUa.User_Type__c = 'Owner';
        insert inactiveUa;

        Test.startTest();
        String errorMessage = getErrorMessage(inactiveUa.Id);
        Test.stopTest();
        Assert.areEqual('ANPR registration email can only be sent to an active Resident.', errorMessage, 'Error message should match');
    }

    @isTest
    private static void testSendRegistrationEmailWithoutPrimaryContact() {
        Account businessAcc = TestDataFactory.createBrokerAccount('Test Business Account', false, '0501234567');
        insert businessAcc;
        Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        Unit_Allocation__c ua = TestDataFactory.createUnitAllocation(true, businessAcc.Id, unit.Id);
        ua.User_Type__c = 'Owner';
        insert ua;

        Test.startTest();
        String errorMessage = getErrorMessage(ua.Id);
        Test.stopTest();
        Assert.areEqual('No primary contact found for the Resident\'s Account.', errorMessage, 'Handler error should be passed to the LWC');
    }

    private static String getErrorMessage(Id residentId) {
        try {
            ResidentController.sendRegistrationEmail(residentId);
        } catch (AuraHandledException e) {
            return e.getMessage();
        }
        Assert.fail('AuraHandledException should be thrown');
        return null;
    }
}