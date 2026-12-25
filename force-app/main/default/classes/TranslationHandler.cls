/*
*********************************************************
Apex Class Name    : TranslationHandler 
Created Date       : Dec 07, 2026
@description       : Returns the Integration Record for a record, field and amount.
Modification Log   :
Ver   Date         : Author                               Modification
1.0   07-12-2026   : Mayur		                          Initial Commit
*********************************************************
*/
public inherited sharing class TranslationHandler {
    private static TranslationHandler instance;

    private TranslationHandler() { }

    public static TranslationHandler getInstance() {
        if(instance == null) {
            instance = new TranslationHandler();
        }
        return instance;
    }

    public IntegrationRecord__c getIntegrationRecord(Id recordId, String fieldApiName, Decimal amount) {
        if(recordId != null && String.isNotBlank(fieldApiName) && amount != null) {
            Map<String, String> paramMap = new Map<String, String>{ 'Param1' => amount.toPlainString(), 'Param2' => fieldApiName };
            return IntegrationRecordService.getInstance().getIntegrationRecord('TRANSLATION_API', 'Update', recordId.getSObjectType().getDescribe().getName(), String.valueOf(recordId), paramMap);
        }
        return null;
    }
}