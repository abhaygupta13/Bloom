/*
* @Author : Raza Chandankeri
* @CreatedDate : 11th JUN 2025
* @Description : BrokerApplicationTriggerHandler
*/
/*****************************************************************************************************
* Version       Author      Date             Comment                                                                       
* 1.0           Raza        11JUN2025        Initial draft 
* 1.1           Swapnil     23NOV2026        Send approval email after the application is approved.
*****************************************************************************************************/
public class BrokerApplicationTriggerHandler implements ITriggerHandler {
    
    private static final String STATUS_APPROVED { get { return 'Approved'; } }
    
    //Use this variable to disable this trigger from transaction
    public static Boolean isTriggerDisabled = false;
    
    //check if the trigger is disabled from transaction
    public Boolean isDisabled(){
        return isTriggerDisabled;
    }
    
    public void beforeInsert(List<sObject> newList) {
    }
    
    public void afterInsert(List<sObject> newList , Map<Id, sObject> newMap) {
        BrokerApplicationTriggerHelper.createDocuments((List<BrokerApplication__c>)newList);
    }
    
    public void beforeUpdate(List<sObject> newList, Map<Id, sObject> newMap, List<sObject> oldList, Map<Id, sObject> oldMap) {
    }
    
    public void afterUpdate(List<sObject> newList, Map<Id, sObject> newMap, List<sObject> oldList, Map<Id, sObject> oldMap) {
        List<BrokerApplication__c> bAppApprovedList = new List<BrokerApplication__c>();
        Map<Id, BrokerApplication__c> oldAppMap = (Map<Id, BrokerApplication__c>) oldMap;
        
        // Collect records where ApprovalStatus changed to 'Approved'
        for (BrokerApplication__c bApp : (List<BrokerApplication__c>) newList) {
            BrokerApplication__c oldApp = oldAppMap != null ? oldAppMap.get(bApp.Id) : null;
            if (bApp.ApprovalStatus__c == STATUS_APPROVED && (oldApp == null || oldApp.ApprovalStatus__c != STATUS_APPROVED)) {
                bAppApprovedList.add(bApp);
            }
        }
        
        // Execute only if there are approved applications
        if (!bAppApprovedList.isEmpty()) {
            // 1. Create/Update Account, Bank Account, Contacts and copy documents
            BrokerApplicationTriggerHelper.checkExistingAndCreateAccount(bAppApprovedList);
            
            // 2. Send Approval Email Notifications (Dubai / Abu Dhabi and other emirates / International)
            BrokerApplicationTriggerHelper.sendApprovalEmails(bAppApprovedList);
        }
    }
    
    public void beforeDelete(List<sObject> oldList , Map<Id, sObject> oldMap) {
        
    }
    
    public void afterDelete(List<sObject> oldList , Map<Id, sObject> oldMap) {
        
    }
    
    public void afterUnDelete(List<sObject> newList, Map<Id, sObject> newMap) {
        
    }
}