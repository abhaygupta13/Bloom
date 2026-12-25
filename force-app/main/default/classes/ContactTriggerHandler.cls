/*
* @Author : Biswajeet Samal
* @CreatedDate : 7th AUG 2024
* @Description : ContactTriggerHandler
*/
/*****************************************************************************************************
* Version       Author      Date             Comment                                                                       
* 1.0           Biswajeet   07AUG2024        Initial draft 
*****************************************************************************************************/
public without sharing class ContactTriggerHandler implements ITriggerHandler{
    private static final string CONTACT_RT_DEV_NAME_BROKER { get { return 'Broker'; } }
    private static final String CASE_RT_DEV_NAME_BROKER_REGISTRATION { get { return 'BrokerAgentRegistrationAndUpdate'; } }
    
    //Use this variable to disable this trigger from transaction
    public static Boolean isTriggerDisabled = false;
    
    //check if the trigger is disabled from transaction
    public Boolean isDisabled(){
        return isTriggerDisabled;
    }
    
    public void beforeInsert(List<sObject> newList) {
        ContactTriggerHelper.handleBeforeInsertFieldUpdates((List<Contact>)newList);
    }
    
    public void afterInsert(List<sObject> newList , Map<Id, sObject> newMap) {
        Id brokerContactRecordTypeId = Utility.getRecordTypeIdByDevName(Contact.SObjectType, CONTACT_RT_DEV_NAME_BROKER);

        List<Contact> contacts = (List<Contact>)newList;
        List<Contact> brokerContacts = new List<Contact>();
        List<Contact> brokerContactsWithAccount = new List<Contact>();
        
        for (Contact con : contacts) {
            if (con.RecordTypeId == brokerContactRecordTypeId) {
                brokerContacts.add(con);
                if (con.AccountId != null) {
                    brokerContactsWithAccount.add(con);
                }
            }
            }
            
        if (!brokerContacts.isEmpty()) {
            ContactTriggerHelper.createDocuments(brokerContacts);
            // BAPP Copies documents from BrokerApplicant__c or Case__c to Contact
            BrokerApplicationTriggerHelper.copyDocumentsFromApplicantOrCase(brokerContacts);
            ContactTriggerHelper.updateCaseWithContactLookup(brokerContacts);
        }
        
        // Call Azure user creation if we found any
        if (!brokerContactsWithAccount.isEmpty()) {
            ContactTriggerHelper.createAzureUser(brokerContactsWithAccount);
        }
    }
    
    public void beforeUpdate(List<sObject> newList, Map<Id, sObject> newMap, List<sObject> oldList, Map<Id, sObject> oldMap) {
        ContactTriggerHelper.handleBeforeUpdateFieldUpdates((List<Contact>)newList,(Map<Id,Contact>)oldMap);
    }
    
    public void afterUpdate(List<sObject> newList, Map<Id, sObject> newMap, List<sObject> oldList, Map<Id, sObject> oldMap) {
        
        List<Contact> contactList = (List<Contact>) newList;
        Map<Id, Contact> oldContactMap = (Map<Id, Contact>) oldMap;
        Map<Id, Contact> newContactMap = (Map<Id, Contact>) newMap;
        
        Id brokerContactRecordTypeId = Utility.getRecordTypeIdByDevName(Contact.SObjectType, CONTACT_RT_DEV_NAME_BROKER);
        ContactTriggerHelper.handleContactUpdates(contactList, oldContactMap);    
        
        Set<Id> caseIds = new Set<Id>();
        Set<Id> applicantIds = new Set<Id>();
        Set<Id> brokerContactIds = new Set<Id>();
        Boolean isBrokerContactRoleUpdated = false;
        
        for (Contact con : contactList) {
            Contact oldCon = oldContactMap.get(con.Id);
            
            if (con.CaseId__c != null) {
                caseIds.add(con.CaseId__c);
            }
            if (con.BrokerApplicant__c != null) {
                applicantIds.add(con.BrokerApplicant__c);
            }
            if (con.RecordTypeId == brokerContactRecordTypeId) {
                brokerContactIds.add(con.Id);
            }
            // Check if BrokerContactRole__c is updated
            if (!isBrokerContactRoleUpdated && oldCon != null && con.BrokerContactRole__c != oldCon.BrokerContactRole__c) {
                isBrokerContactRoleUpdated = true;
            }
        }
        
        // Case Document Sync
        Set<Id> validCaseIds = CaseService.getValidBrokerCaseIds(caseIds, CASE_RT_DEV_NAME_BROKER_REGISTRATION);
        if (!validCaseIds.isEmpty()) {
            ContactTriggerHelper.syncDocumentsToContact(contactList, validCaseIds, 'CASE');
        }

        // Applicant Document Sync
        if (!applicantIds.isEmpty()) {
            ContactTriggerHelper.syncDocumentsToContact(contactList, applicantIds, 'APPLICANT');
        }
        
        // Broker Contact Field Updates
        if (!brokerContactIds.isEmpty()) {
            ContactTriggerHelper.handleBrokerAfterUpdateFieldUpdates(contactList, oldContactMap);
        }
        
        // Update Contact Documents only if Role is updated
        if (isBrokerContactRoleUpdated) {
            ContactTriggerHelper.updateContactDocuments(contactList, newContactMap, (List<Contact>) oldList, oldContactMap);
        }
    }
    
    
    public void beforeDelete(List<sObject> oldList , Map<Id, sObject> oldMap) {
        
    }
    
    public void afterDelete(List<sObject> oldList , Map<Id, sObject> oldMap) {
        
    }
    
    public void afterUnDelete(List<sObject> newList, Map<Id, sObject> newMap) {
        
    }
}