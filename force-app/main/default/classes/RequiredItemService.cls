/*****************************************************************************************
Class       : RequiredItemService
Author      : Swapnil Patil 
Description : Required Item service class
test Class  : RequiredItemTest
Created Date: 12 AUG 2024
*****************************************************************************************/
public class RequiredItemService {
    
    private static RequiredItemService instance;
    
    private RequiredItemService() {}
    
    public static RequiredItemService getInstance() { 
        if(instance == null) {
            instance = new RequiredItemService();
        }
        return instance;
    }
    
    // Get Required Items by Single Case Id
    public List<RequiredItem__c> getRequiredItemsByCaseId(Id caseId){
        return [SELECT Id,Case__c,ItemType__c,ProjectName__c,ProjectType__c,Quantity__c,AdditionalNotes__c FROM RequiredItem__c WHERE Case__c = :caseId];
    }
    
    public Map<Id, List<RequiredItem__c>> getRequiredItemsByCaseIds(Set<Id> caseIds){
        Map<Id, List<RequiredItem__c>> caseIdToItemsMap = new Map<Id, List<RequiredItem__c>>();
        if(caseIds == null || caseIds.isEmpty()) return caseIdToItemsMap;
        
        for(RequiredItem__c item : [SELECT Id, Case__c, ItemType__c, ProjectName__c, ProjectType__c, Quantity__c, AdditionalNotes__c 
                                    FROM RequiredItem__c 
                                    WHERE Case__c IN :caseIds]){
            if(!caseIdToItemsMap.containsKey(item.Case__c)){
                caseIdToItemsMap.put(item.Case__c, new List<RequiredItem__c>());
            }
            caseIdToItemsMap.get(item.Case__c).add(item);
        }
        return caseIdToItemsMap;
    }
    
    // Insert Required Items
    public List<RequiredItem__c> insertRequiredItems(List<RequiredItem__c> itemList){
        if(itemList != null && !itemList.isEmpty()){
            insert itemList;
        }
        return itemList;
    }
    
    // Update Required Items
    public List<RequiredItem__c> updateRequiredItems(List<RequiredItem__c> itemList){
        if(itemList != null && !itemList.isEmpty()){
            update itemList;
        }
        return itemList;
    }
    
    // Upsert Required Items
    public List<RequiredItem__c> upsertRequiredItems(List<RequiredItem__c> itemList){
        if(itemList != null && !itemList.isEmpty()){
            upsert itemList;
        }
        return itemList;
    }
    
    // Delete Required Items
    public void deleteRequiredItems(List<RequiredItem__c> itemList){
        if(itemList != null && !itemList.isEmpty()){
            delete itemList;
        }
    }
}