/*
*********************************************************
Apex Class Name    : AssignedResourceTriggerHandler 
Created Date       : Oct 22, 2026
@description       : This class is handler class for Assigned Resource trigger.
@author            : Abhay Gupta
Modification Log   :
Ver   Date         : Author                               Modification
1.0   22-10-2026   : Abhay Gupta                           Initial Commit
*********************************************************
*/
public class AssignedResourceTriggerHandler implements ITriggerHandler {
    
    //Use this variable to disable this trigger from transaction
    public static Boolean isTriggerDisabled = false;
    
    //check if the trigger is disabled from transaction
    public Boolean isDisabled(){
        return isTriggerDisabled;
    }
    
    public void beforeInsert(List<sObject> newList) {
        
    }
    
    public void afterInsert(List<sObject> newList , Map<Id, sObject> newMap) {   
        AssignedResourceTriggerHelper.updateStatusAndOwnerIdOnWOAndSA((List<AssignedResource>) newList, null);
    }
    
    public void beforeUpdate(List<sObject> newList, Map<Id, sObject> newMap, List<sObject> oldList, Map<Id, sObject> oldMap) {
        
    }
    
    public void afterUpdate(List<sObject> newList, Map<Id, sObject> newMap,  List<sObject> oldList, Map<Id, sObject> oldMap) {
        AssignedResourceTriggerHelper.updateStatusAndOwnerIdOnWOAndSA((List<AssignedResource>) newList, (Map<Id, AssignedResource>)oldMap);
    }
    
    public void beforeDelete(List<sObject> oldList , Map<Id, sObject> oldMap) {
        
    }
    
    public void afterDelete(List<sObject> oldList , Map<Id, sObject> oldMap) {
        
    }
    
    public void afterUnDelete(List<sObject> newList, Map<Id, sObject> newMap) {
        
    }
}