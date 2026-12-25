/*****************************************************************************************
Class       : TranslationHandlerTest
Author      : Mayur
Description : Test class for TranslationHandler
Created Date: 07 DEC 2026
*****************************************************************************************/
@isTest
private class TranslationHandlerTest {

    private static Id getDummyId(Schema.SObjectType objType) {
        return Id.valueOf(objType.getDescribe().getKeyPrefix() + '000000000001');
    }

    @isTest
    static void testGetIntegrationRecordForCase() {
        Id caseId = getDummyId(Case.SObjectType);
        Test.startTest();
        IntegrationRecord__c objRecord = TranslationHandler.getInstance().getIntegrationRecord(caseId, 'BillingToCompleteAmountInArabic__c', 1250000);
        Test.stopTest();
        System.assertNotEquals(null, objRecord);
        System.assertEquals('TRANSLATION_API', objRecord.Type__c);
        System.assertEquals('Update', objRecord.Action__c);
        System.assertEquals('Case', objRecord.ObjectAPIName__c);
        System.assertEquals(String.valueOf(caseId), objRecord.RecordId__c);
        System.assertEquals('1250000', objRecord.Param1__c);
        System.assertEquals('BillingToCompleteAmountInArabic__c', objRecord.Param2__c);
        System.assertEquals(null, objRecord.Id, 'Record must not be inserted by the handler');
    }

    @isTest
    static void testGetIntegrationRecordForSalesOrder() {
        Id salesOrderId = getDummyId(SalesOrder__c.SObjectType);
        IntegrationRecord__c objRecord = TranslationHandler.getInstance().getIntegrationRecord(salesOrderId, 'Sales_Order_Pending_Amount_in_Words_Arab__c', 5000.50);
        System.assertEquals('SalesOrder__c', objRecord.ObjectAPIName__c);
        System.assertEquals('5000.50', objRecord.Param1__c);
        System.assertEquals('Sales_Order_Pending_Amount_in_Words_Arab__c', objRecord.Param2__c);
    }

    @isTest
    static void testBlankInputs() {
        Id caseId = getDummyId(Case.SObjectType);
        TranslationHandler objHandler = TranslationHandler.getInstance();
        System.assertEquals(null, objHandler.getIntegrationRecord(null, 'BillingToCompleteAmountInArabic__c', 100));
        System.assertEquals(null, objHandler.getIntegrationRecord(caseId, '', 100));
        System.assertEquals(null, objHandler.getIntegrationRecord(caseId, 'BillingToCompleteAmountInArabic__c', null));
    }

    @isTest
    static void testInsertIntegrationRecord() {
        Id caseId = getDummyId(Case.SObjectType);
        Test.startTest();
        IntegrationRecordService.getInstance().insertIntegrationRecords(new List<IntegrationRecord__c>{
            TranslationHandler.getInstance().getIntegrationRecord(caseId, 'ResalePriceInArabicWords__c', 750000)
        });
        Test.stopTest();
        IntegrationRecord__c objRecord = [SELECT Type__c, Action__c, ObjectAPIName__c, Param1__c, Param2__c FROM IntegrationRecord__c LIMIT 1];
        System.assertEquals('TRANSLATION_API', objRecord.Type__c);
        System.assertEquals('ResalePriceInArabicWords__c', objRecord.Param2__c);
    }
}