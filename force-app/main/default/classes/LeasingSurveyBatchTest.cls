/*****************************************************************************************
Class       : LeasingSurveyBatchTest
Author      : Rushikesh Jadhav
Description : Test class for LeasingSurveyBatch
Created Date: 05 October 2026
*****************************************************************************************/
@isTest
public class LeasingSurveyBatchTest {

    @TestSetup
    static void setupTestData() {
        Account account = TestDataFactory.createPersonalAccount('TenantLast', '01010101', '1234567890', 'tenant@test.com');
        account.CustomerType__c = 'Resident';
        insert account;

        Project__c project = TestDataFactory.createProject('ProjectLeasing', Date.today() - 30);
        insert project;

        Unit__c unit1 = TestDataFactory.createUnit(project.Id, 'L-101', 'Unassigned');
        unit1.Project__c = project.Id;
        unit1.RegistrationDate__c = Date.today();
        unit1.SAP_Unit_Number__c = 'SAP-L101';
        unit1.PropertyUsage__c = 'Residential';
        
        Unit__c unit2 = TestDataFactory.createUnit(project.Id, 'L-102', 'Unassigned');
        unit2.Project__c = project.Id;
        unit2.RegistrationDate__c = Date.today();
        unit2.SAP_Unit_Number__c = 'SAP-L102';
        unit2.PropertyUsage__c = 'Residential';
        
        Unit__c unit3 = TestDataFactory.createUnit(project.Id, 'L-103', 'Unassigned');
        unit3.Project__c = project.Id;
        unit3.RegistrationDate__c = Date.today();
        unit3.SAP_Unit_Number__c = 'SAP-L103';
        unit3.PropertyUsage__c = 'Commercial';
        insert new List<Unit__c>{ unit1, unit2, unit3 };

        Date fiveDaysAgo = Date.today().addDays(-5);

        // Eligible New Leasing Order (Start Date = 5 days ago, Signed, SAP Synced, Residential)
        LeasingOrder__c loNew = new LeasingOrder__c(
            Account__c = account.Id,
            Unit__c = unit1.Id,
            Project__c = project.Id,
            LeaseType__c = 'New',
            LeasingStartDate__c = fiveDaysAgo,
            isLeasingContractSigned__c = true,
            LeasingSAPContractId__c = 'SAP-TEST-001'
        );

        // Eligible Renewal Leasing Order (Start Date = 5 days ago, Signed, SAP Synced, Residential)
        LeasingOrder__c loRenewal = new LeasingOrder__c(
            Account__c = account.Id,
            Unit__c = unit2.Id,
            Project__c = project.Id,
            LeaseType__c = 'Renewal',
            LeasingStartDate__c = fiveDaysAgo,
            isLeasingContractSigned__c = true,
            LeasingSAPContractId__c = 'SAP-TEST-002'
        );

        // Ineligible Leasing Order (Commercial unit and start date today)
        LeasingOrder__c loIneligible = new LeasingOrder__c(
            Account__c = account.Id,
            Unit__c = unit3.Id,
            Project__c = project.Id,
            LeaseType__c = 'New',
            LeasingStartDate__c = Date.today()
        );

        insert new List<LeasingOrder__c>{ loNew, loRenewal, loIneligible };
    }

    @isTest
    static void testBatchExecution() {
        // Set eligible orders to Leased
        List<LeasingOrder__c> ordersToUpdate = [
            SELECT Id, Status__c, isLeasingContractSigned__c, LeasingSAPContractId__c 
            FROM LeasingOrder__c 
            WHERE LeasingStartDate__c = :Date.today().addDays(-5)
        ];
        for (LeasingOrder__c lo : ordersToUpdate) {
            lo.Status__c = 'Leased';
            lo.isLeasingContractSigned__c = true;
            lo.LeasingSAPContractId__c = 'SAP-TEST-001';
        }
        update ordersToUpdate;

        Test.startTest();
        LeasingSurveyBatch batch = new LeasingSurveyBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();

        // Verify Surveys were created for the 2 eligible orders
        List<Survey__c> createdSurveys = [
            SELECT Id, SurveyType__c, LeasingOrder__c 
            FROM Survey__c 
            WHERE LeasingOrder__c IN :ordersToUpdate
        ];
        System.assertEquals(2, createdSurveys.size(), 'Two surveys should have been created for the eligible residential orders.');

        for (Survey__c sv : createdSurveys) {
            System.assert(
                sv.SurveyType__c == 'New Leasing Survey' || sv.SurveyType__c == 'Renewal Survey',
                'Survey type must be either New Leasing Survey or Renewal Survey'
            );
        }
    }

    @isTest
    static void testCustomQueryExecution() {
        LeasingOrder__c lo = [SELECT Id FROM LeasingOrder__c WHERE LeaseType__c = 'New' LIMIT 1];
        lo.Status__c = 'Leased';
        lo.isLeasingContractSigned__c = true;
        lo.LeasingSAPContractId__c = 'SAP-TEST-001';
        update lo;

        String customQuery = 'SELECT Id, Account__c, Account__r.PersonEmail, LeasingStartDate__c, Status__c FROM LeasingOrder__c WHERE Id = \'' + lo.Id + '\'';
        Test.startTest();
        Database.executeBatch(new LeasingSurveyBatch(customQuery), 1);
        Test.stopTest();

        List<Survey__c> createdSurveys = [
            SELECT Id, SurveyType__c, Email__c, LeasingOrder__c, ProjectName__c 
            FROM Survey__c 
            WHERE LeasingOrder__c = :lo.Id
        ];
        System.assert(createdSurveys.size() >= 1, 'Survey should have been created for custom query leasing order.');
    }

    @isTest
    static void testSchedulableExecution() {
        Test.startTest();
        String cronExp = '0 0 8 * * ?';
        String jobId = System.schedule('Test LeasingSurveyBatch Schedule', cronExp, new LeasingSurveyBatch());
        Test.stopTest();

        CronTrigger ct = [SELECT Id, CronExpression, State FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(cronExp, ct.CronExpression, 'Cron expression should match.');
    }
}