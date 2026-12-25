/*****************************************************************************************
Class       : PaymentReminderNotificationBatchTest
Author      : Dhanraj Poojary
Description : PaymentReminderNotificationBatch Test Class
Test Class  : 
Created Date: 06 JAN 2025 
*****************************************************************************************/

@istest
public class PaymentReminderNotificationBatchTest {
    
    @TestSetup
    static void setupTestData(){
        // Test data for Project__c and related Units
        Account acc = TestDataFactory.createBrokerAccount('test', false, '1122334455');
        insert acc;
        
        Contact con = TestDataFactory.createContact('test', acc.Id, true, 'test@gmail.com');
        insert con;
        
        Opportunity opp = TestDataFactory.createOpportunity(null, null,null, acc.Id, null, null, null, null);
        insert opp;
        
        //Test data for Project__c and related Units
        Project__c project = TestDataFactory.createProject('ProjectTest', Date.today() - 1);
        insert project;
        
        List<BankAccount__c> bankList = new List<BankAccount__c>();
        BankAccount__c bankAcc = TestDataFactory.createBankAccount('Test Normal Bank', 'Normal', project.Id);
        BankAccount__c bankAcc1 = TestDataFactory.createBankAccount('Test Handover Bank', 'Handover', project.Id);
        bankList.add(bankAcc);
        bankList.add(bankAcc1);
        insert bankList;
        
        Unit__c u = TestDataFactory.createUnit(project.Id, 'A1-G01', 'Unassigned');
        u.Project__c = project.Id;
        u.RegistrationDate__c = Date.today();
        insert u;
        
        SalesOrder__c salesOrder = TestDataFactory.createSalesOrder(acc.Id, opp.Id, 'Sold', date.newinstance(2024, 10, 10), u.Id, 18181818);
        insert salesOrder;
        
        PaymentPlan__c paymentPlan = TestDataFactory.createPaymentPlan('Test Plan');
        insert paymentPlan;
        paymentPlan.Project__c = project.Id;
        update paymentPlan;
        
        List<PaymentInstallments__c> paymentInstallmentsList = new List<PaymentInstallments__c>();
        PaymentInstallments__c paymentInstallments1 = TestDataFactory.createPaymentInstallment(paymentPlan.Id, 1, 6);
        PaymentInstallments__c paymentInstallments2 = TestDataFactory.createPaymentInstallment(paymentPlan.Id, 2, 6);
        paymentInstallmentsList.add(paymentInstallments1); paymentInstallmentsList.add(paymentInstallments2);
        insert paymentInstallmentsList;
        
        List<InstallmentLines__c> installmentLinesList = new List<InstallmentLines__c>();
        InstallmentLines__c installmentLines1 = TestDataFactory.createInstallmentLines(salesOrder.Id, 50500, 20000 , 2, paymentPlan.Id, paymentInstallmentsList[0].Id);
        installmentLinesList.add(installmentLines1);
        InstallmentLines__c installmentLines2 = TestDataFactory.createInstallmentLines(salesOrder.Id, 50500, 20000 , 3, paymentPlan.Id, paymentInstallmentsList[1].Id);
        installmentLines2.Type__c = 'Post Handover Installment';
        installmentLinesList.add(installmentLines2);
        insert installmentLinesList;
        
    }
    
    private static List<InstallmentLines__c> getScope() {
        return [
            SELECT Id, Name, Description__c, SalesOrder__r.Unit__r.Project__r.Name, SalesOrder__r.Unit__r.Name,
                   SalesOrder__r.Account__c, SalesOrder__r.Account__r.Name, SalesOrder__r.Account__r.isPersonAccount,
                   SalesOrder__r.Account__r.PersonContactId, SalesOrder__r.Account__r.PersonContact.Name,
                   SalesOrder__r.Account__r.NameinArabic__c, SalesOrder__r.Contact__c, SalesOrder__r.Contact__r.Name,
                   SalesOrder__r.Status__c, PendingAmount__c, InstallmentDate__c, Due_Date__c,
                   SalesOrder__r.Unit__r.Project__c, SalesOrder__r.Unit__r.Project__r.FirstPaymentReminder__c,
                   SalesOrder__r.Unit__r.Project__r.SecondPaymentReminder__c,
                   SalesOrder__r.Unit__r.Project__r.ThirdPaymentReminder__c,
                   SalesOrder__r.Unit__r.Project__r.ProjectNameArabic__c, InstallmentNumber__c,
                   SalesOrder__r.Unit__r.Project__r.SendPaymentReminder__c,
                   SalesOrder__r.Unit__r.Project__r.SendInstallmentPaymentReminder__c,
                   SalesOrder__r.Unit__r.Project__r.SendPHPPPaymentReminder__c,
                   SalesOrder__r.Unit__r.BuildingSectionName__r.Primary_Account_Installment__c,
                   SalesOrder__r.Unit__r.BuildingSectionName__r.HandoverAccountInstallment__c,
                   SalesOrder__r.Unit__r.BuildingSectionName__r.PHPPAccountInstallment__c,
                   Type__c, SalesOrder__r.Account__r.PersonContact.Email, SalesOrder__r.Contact__r.Email,
                   SalesOrder__r.Virtual_Bank_Account_Number__c, SalesOrder__r.Virtual_Account_IBAN__c,
                   OutstandingAmount__c
            FROM InstallmentLines__c
        ];
    }
    
    @istest
    public static void testmethod1(){
        Account objAccount = [SELECT Id FROM Account LIMIT 1];
        Contact objContact = [SELECT Id FROm Contact LIMIT 1];
        SalesOrder__c objSalesOrder = [SELECT Id,Contact__c FROM SalesOrder__c LIMIT 1];
        objSalesOrder.Contact__c = objContact.Id;
        update objSalesOrder;
        Date today = Date.today();
        Date thirtyDaysFromToday = today.addDays(30);
        Project__c objProject = [SELECT Id, Name FROM Project__c LIMIT 1];
        objProject.FirstPaymentReminder__c = 30;
        objProject.SendPaymentReminder__c = true;
        objProject.SendPHPPPaymentReminder__c = true;
        update objProject;
        
        List<InstallmentLines__c> installmentList = [SELECT Id, SalesOrder__r.Unit__r.DARIRegistration__c, ClearedAmount__c, BrokerCommissionCreated__c, InstallmentNumber__c, SalesOrder__r.Broker_Agency__c, SalesOrder__r.Status__c, SalesOrder__r.SoldDate__c,PendingAmount__c,InstallmentDate__c FROM InstallmentLines__c];
        System.debug('installmentline-->>'+installmentList);
        
        for(InstallmentLines__c objInstallment : installmentList){
            objInstallment.InstallmentDate__c = thirtyDaysFromToday;
            objInstallment.RevisedDate__c = thirtyDaysFromToday;
        }
        
        update installmentList;
        
        Test.startTest();
        new PaymentReminderNotificationBatch().execute((Database.BatchableContext) null, getScope());
        Test.stopTest();
    }
    
    @istest
    public static void testmethod2(){
        Account objAccount = [SELECT Id FROM Account LIMIT 1];
        Contact objContact = [SELECT Id FROm Contact LIMIT 1];
        SalesOrder__c objSalesOrder = [SELECT Id,Contact__c FROM SalesOrder__c LIMIT 1];
        objSalesOrder.Contact__c = objContact.Id;
        update objSalesOrder;
        Date today = Date.today();
        Date sevenDaysFromToday = today.addDays(14);
        Project__c objProject = [SELECT Id, Name FROM Project__c LIMIT 1];
        objProject.SecondPaymentReminder__c = 14;
        objProject.SendPaymentReminder__c = true;
        objProject.SendPHPPPaymentReminder__c = true;
        update objProject;
        
        List<InstallmentLines__c> installmentList = [SELECT Id, SalesOrder__r.Unit__r.DARIRegistration__c, ClearedAmount__c, BrokerCommissionCreated__c, InstallmentNumber__c, SalesOrder__r.Broker_Agency__c, SalesOrder__r.Status__c, SalesOrder__r.SoldDate__c,PendingAmount__c,InstallmentDate__c FROM InstallmentLines__c];
        System.debug('installmentline-->>'+installmentList);
        
        for(InstallmentLines__c objInstallment : installmentList){
            objInstallment.InstallmentDate__c = sevenDaysFromToday;
            objInstallment.RevisedDate__c = sevenDaysFromToday;
        }
        
        update installmentList;
        
        Test.startTest();
        new PaymentReminderNotificationBatch().execute((Database.BatchableContext) null, getScope());
        Test.stopTest();
    }
    
    @istest
    public static void testmethod3(){
        BankAccountService objBankAccountService = BankAccountService.getInstance();
        
        Account objAccount = [SELECT Id FROM Account LIMIT 1];
        Contact objContact = [SELECT Id FROm Contact LIMIT 1];
        SalesOrder__c objSalesOrder = [SELECT Id,Contact__c FROM SalesOrder__c LIMIT 1];
        objSalesOrder.Contact__c = objContact.Id;
        update objSalesOrder;
        Date today = Date.today();
        Date oneDaysFromToday = today.addDays(1);
        Project__c objProject = [SELECT Id, Name FROM Project__c LIMIT 1];
        objProject.ThirdPaymentReminder__c = 1;
        objProject.SendPaymentReminder__c = true;
        objProject.SendPHPPPaymentReminder__c = true;
        update objProject;
        objBankAccountService.getBankAccountByProject('Test', objProject.Name);
        objBankAccountService.getBankAccountByProjectIds('Test', objProject.Id);
        List<InstallmentLines__c> installmentList = [SELECT Id, SalesOrder__r.Unit__r.DARIRegistration__c, ClearedAmount__c, BrokerCommissionCreated__c, InstallmentNumber__c, SalesOrder__r.Broker_Agency__c, SalesOrder__r.Status__c, SalesOrder__r.SoldDate__c,PendingAmount__c,InstallmentDate__c FROM InstallmentLines__c];
        System.debug('installmentline-->>'+installmentList);
        
        for(InstallmentLines__c objInstallment : installmentList){
            objInstallment.InstallmentDate__c = oneDaysFromToday;
            objInstallment.RevisedDate__c = oneDaysFromToday;
        }
        
        update installmentList;
        
        Test.startTest();
        new PaymentReminderNotificationBatch().execute((Database.BatchableContext) null, getScope());
        Test.stopTest();
    }
    
    @isTest
    private static void testSchedule() {
        Test.startTest();
        String sch = '0 0 23 * * ?';
        System.schedule('PaymentReminderNotificationBatch',sch,new PaymentReminderNotificationBatch());
        Test.stopTest();
    }
}