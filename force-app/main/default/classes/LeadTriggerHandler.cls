/*
*********************************************************************
Apex Class Name    : LeadTriggerHandler
Created Date       : Sept 14, 2023
@description       : This class is handler class for Lead Trigger.
Modification Log   :
Ver   	Date         		 Author                     Modification
1.0   	14-09-2023    	 	 Biswajeet Samal            Initial Draft
2.0   	26-11-2026      	 Abhay Gupta				Optimized the code		
**********************************************************************
*/
public without sharing class LeadTriggerHandler  implements ITriggerHandler{
    
    //Use this variable to disable this trigger from transaction
    public static Boolean isTriggerDisabled = false;
    
    //check if the trigger is disabled from transaction
    public Boolean isDisabled(){
        return isTriggerDisabled;
    }
    
    public void beforeInsert(List<sObject> newList) {
        LeadTriggerHelper.handleBeforeInsert((List<Lead>)newList);
    }
    
    public void afterInsert(List<sObject> newList , Map<Id, sObject> newMap) {

    }
    
    public void beforeUpdate(List<sObject> newList, Map<Id, sObject> newMap, List<sObject> oldList, Map<Id, sObject> oldMap) {
        LeadTriggerHelper.handleBeforeUpdate((List<Lead>)newList,(Map<Id,Lead>)oldMap);
    }
    
    public void afterUpdate(List<sObject> newList, Map<Id, sObject> newMap,  List<sObject> oldList, Map<Id, sObject> oldMap) {
        LeadTriggerHelper.handleAfterUpdate((List<Lead>)newList,(Map<Id,Lead>)oldMap);
        LeadTriggerHelper.markTaskComplete((Map<Id,Lead>)oldMap); 
        
    }
    
    public void beforeDelete(List<sObject> oldList , Map<Id, sObject> oldMap) {
        
    }
    
    public void afterDelete(List<sObject> oldList , Map<Id, sObject> oldMap) {
        
    }
    
    public void afterUnDelete(List<sObject> newList, Map<Id, sObject> newMap) {
        
    }
}