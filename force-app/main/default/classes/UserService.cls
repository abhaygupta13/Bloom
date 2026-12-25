/*
* @Author : Biswajeet Samal
* @CreatedDate : 7th AUG 2024
* @Description : User object service class
*/
/*****************************************************************************************************
* Version       Author      Date             Comment                                                                       
* 1.0           Biswajeet   07AUG2024        Initial draft 
* 2.0           Jayprakash  20AUG2024        Implemented GIS Integration
* 3.0           Mayank      26NOV2026        Added getQueueMemberEmailsByQueueIds for Community Management Email-to-Case assignment email
*****************************************************************************************************/
public inherited sharing class UserService {
    
    private static UserService instance;
    
    private UserService() {
        
    }
    
    public static UserService getInstance() {
        if(instance == null) {
            instance = new UserService();
        }
        return instance;
    }
    
    public Boolean hasBypassEmail() {
        return FeatureManagement.checkPermission('BypassEmail');
    }
    
    public Boolean hasBypassIntegration() {
        return FeatureManagement.checkPermission('BypassIntegration');
    }
    
    public Boolean hasBypassTrigger() {
        return FeatureManagement.checkPermission('BypassTrigger');
    }
    
    public User getUsersById(Id userId) {
        return [SELECT Id, Name, Name_In_Arabic__c, ProfileId, BusinessHour__c, Title, Email, Phone, ClickToDialSkill__c FROM User WHERE Id =: userId];
    }
    
    public List<User> getUsersByIds(Set<Id> userIds) {
        return [SELECT Id, Name, ProfileId, Title, BusinessHour__c, Email, ManagerId, Manager.Email, Manager.ManagerId, Manager.Manager.Email FROM User WHERE Id IN :userIds];
    }

    public List<User> getUsersByEmails(Set<String> salesManagerEmailSet){
        return [SELECT Id, Name, ProfileId, Email, BusinessHour__c, isActive FROM User WHERE Email IN :salesManagerEmailSet];
    }
     public List<User> getUsersByEmail(String userEmail){
        return [SELECT Id FROM User WHERE Email = :userEmail AND isActive = true LIMIT 1];
    }
    
    
    public List<User> getUserIdByUserName(String userName) {

        return [SELECT Id FROM User WHERE username=:userName];
    
    }
    //BAPP
    public List<User> getUsersByTitles(List<String> titles) {
        return [SELECT Id, Name, Title, Email, Phone, ProfileId FROM User WHERE Title IN :titles];
    }
    //Rushikesh
    public List<User> getActiveUsersWithEmailByIds(Set<Id> userIds) {
        if (userIds == null || userIds.isEmpty()) {
            return new List<User>();
        }
        return [
            SELECT Id, Name, Email
            FROM User
            WHERE Id IN :userIds
            AND IsActive = true
            AND Email != null
        ];
    }
    
    public Map<Id, Set<String>> getQueueMemberEmailsByQueueIds(Set<Id> queueIds) {
        Map<Id, Set<String>> memberEmailsByQueueId = new Map<Id, Set<String>>();
        Map<Id, Set<Id>> queueIdsByMemberUserId = new Map<Id, Set<Id>>();
        for(GroupMember member : GroupService.getGroupMembersByGroupIds(queueIds)) {
            if(member.UserOrGroupId.getSObjectType() == User.SObjectType) {
                if(!queueIdsByMemberUserId.containsKey(member.UserOrGroupId)) {
                    queueIdsByMemberUserId.put(member.UserOrGroupId, new Set<Id>());
                }
                queueIdsByMemberUserId.get(member.UserOrGroupId).add(member.GroupId);
            }
        }
        for(User activeUser : getActiveUsersWithEmailByIds(queueIdsByMemberUserId.keySet())) {
            for(Id queueId : queueIdsByMemberUserId.get(activeUser.Id)) {
                if(!memberEmailsByQueueId.containsKey(queueId)) {
                    memberEmailsByQueueId.put(queueId, new Set<String>());
                }
                memberEmailsByQueueId.get(queueId).add(activeUser.Email);
            }
        }
        return memberEmailsByQueueId;
    }

    public Map<Id, User> getActiveUsersByIds(Set<Id> userIds) {
        Map<Id, User> userMap = new Map<Id, User>([SELECT Id, Name, Email, Phone, MobilePhone, TimeZoneSidKey FROM User WHERE Id = :userIds AND isActive = true]);
        return userMap;
    }
    
    public List<PermissionSetAssignment> getPSAByAssigneedIdAndEntityId(Set<Id> userIds, Id entityId) {
        return [SELECT AssigneeId FROM PermissionSetAssignment WHERE AssigneeId IN :userIds AND PermissionSetId IN (SELECT ParentId FROM SetupEntityAccess WHERE SetupEntityId = :entityId)];
    }
    
    public List<User> getUsersByNameOrUsername(Set<String> names) {
        if (names == null || names.isEmpty()) {
            return new List<User>();
        }
        return [SELECT Id, Name, Email, Username, IsActive FROM User WHERE (Name IN :names OR Username IN :names) AND IsActive = true];
    }

    //PRASHANT
    public User getHeadOfSalesUser(){
        return [SELECT Id, Name, Email FROM User WHERE Profile.Name='Executive Director Sales CRM & Leasing' AND IsActive=true LIMIT 1 ];
    }

    public List<User> getUsersAndManagerDetailsByUserIds(Set<Id> userIds) {
        return [SELECT Id, Name, ProfileId, Title, Email, ManagerId, Manager.Email, Manager.ManagerId, Manager.Manager.Email FROM User WHERE Id IN :userIds];
    }
}