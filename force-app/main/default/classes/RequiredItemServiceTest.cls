/*****************************************************************************************
Class       : RequiredItemServiceTest
Author      : Swapnil Patil 
Description : Required Item service class
Apex Class  : RequiredItem
Created Date: 12 AUG 2026
*****************************************************************************************/
@isTest
public class RequiredItemServiceTest {

    @testSetup
    static void setupTestData() {
        Id recordTypeId;
        for (Schema.RecordTypeInfo rti : Schema.SObjectType.Case.getRecordTypeInfos()) {
            if (rti.isAvailable() && !rti.isMaster()) {
                recordTypeId = rti.getRecordTypeId();
                if (rti.getDeveloperName() == 'Post_Sale_Payment_Deferral') {
                    break;
                }
            }
        }

        Case c1 = new Case(
            Subject = 'Test Case 1',
            Origin = 'Email',
            Status = 'Assigned',
            Step__c = '1',
            Description = 'Test Case 1 Description'
        );
        Case c2 = new Case(
            Subject = 'Test Case 2',
            Origin = 'Email',
            Status = 'Assigned',
            Step__c = '1',
            Description = 'Test Case 2 Description'
        );
        if (recordTypeId != null) {
            c1.RecordTypeId = recordTypeId;
            c2.RecordTypeId = recordTypeId;
        }
        insert new List<Case>{ c1, c2 };

        RequiredItem__c item1 = new RequiredItem__c(
            Case__c = c1.Id,
            ItemType__c = 'Mockup',
            ProjectName__c = 'Project A',
            ProjectType__c = 'Residential',
            Quantity__c = '2',
            AdditionalNotes__c = 'Notes for item 1'
        );

        RequiredItem__c item2 = new RequiredItem__c(
            Case__c = c1.Id,
            ItemType__c = 'Flyer',
            ProjectName__c = 'Project A',
            ProjectType__c = 'Residential',
            Quantity__c = '100',
            AdditionalNotes__c = 'Notes for item 2'
        );

        RequiredItem__c item3 = new RequiredItem__c(
            Case__c = c2.Id,
            ItemType__c = 'Roll Up Banner',
            ProjectName__c = 'Project B',
            ProjectType__c = 'Commercial',
            Quantity__c = '1',
            AdditionalNotes__c = 'Notes for item 3'
        );

        insert new List<RequiredItem__c>{ item1, item2, item3 };
    }

    @isTest
    static void testGetInstance() {
        Test.startTest();
        RequiredItemService instance1 = RequiredItemService.getInstance();
        RequiredItemService instance2 = RequiredItemService.getInstance();
        Test.stopTest();

        System.assertNotEquals(null, instance1, 'Instance should not be null');
        System.assertEquals(instance1, instance2, 'getInstance should return the same singleton instance');
    }

    @isTest
    static void testGetRequiredItemsByCaseId() {
        Case c1 = [SELECT Id FROM Case WHERE Subject = 'Test Case 1' LIMIT 1];

        Test.startTest();
        List<RequiredItem__c> items = RequiredItemService.getInstance().getRequiredItemsByCaseId(c1.Id);
        List<RequiredItem__c> emptyItems = RequiredItemService.getInstance().getRequiredItemsByCaseId(null);
        Test.stopTest();

        System.assertEquals(2, items.size(), 'Case 1 should have 2 required items');
        System.assertEquals(0, emptyItems.size(), 'Null case id should return empty list');
    }

    @isTest
    static void testGetRequiredItemsByCaseIds() {
        Map<Id, Case> caseMap = new Map<Id, Case>([SELECT Id, Subject FROM Case]);
        Set<Id> caseIds = caseMap.keySet();

        Test.startTest();
        Map<Id, List<RequiredItem__c>> resultMap = RequiredItemService.getInstance().getRequiredItemsByCaseIds(caseIds);
        Map<Id, List<RequiredItem__c>> emptyMap = RequiredItemService.getInstance().getRequiredItemsByCaseIds(new Set<Id>());
        Test.stopTest();

        System.assertEquals(2, resultMap.size(), 'Map should contain entries for both cases');
        for (Case c : caseMap.values()) {
            if (c.Subject == 'Test Case 1') {
                System.assertEquals(2, resultMap.get(c.Id).size(), 'Case 1 should map to 2 items');
            } else if (c.Subject == 'Test Case 2') {
                System.assertEquals(1, resultMap.get(c.Id).size(), 'Case 2 should map to 1 item');
            }
        }
        System.assertEquals(0, emptyMap.size(), 'Empty case ids should return empty map');
    }

    @isTest
    static void testInsertRequiredItems() {
        Case c1 = [SELECT Id FROM Case WHERE Subject = 'Test Case 1' LIMIT 1];
        RequiredItem__c newItem = new RequiredItem__c(
            Case__c = c1.Id,
            ItemType__c = 'Brochure',
            Quantity__c = '50',
            AdditionalNotes__c = 'New brochure item'
        );

        Test.startTest();
        List<RequiredItem__c> insertedList = RequiredItemService.getInstance().insertRequiredItems(new List<RequiredItem__c>{ newItem });
        List<RequiredItem__c> nullList = RequiredItemService.getInstance().insertRequiredItems(null);
        List<RequiredItem__c> emptyList = RequiredItemService.getInstance().insertRequiredItems(new List<RequiredItem__c>());
        Test.stopTest();

        System.assertNotEquals(null, insertedList[0].Id, 'Inserted item must have an Id');
        System.assertEquals(null, nullList, 'Null list input should return null');
        System.assertEquals(0, emptyList.size(), 'Empty list input should return empty list');
    }

    @isTest
    static void testUpdateRequiredItems() {
        RequiredItem__c item = [SELECT Id, AdditionalNotes__c FROM RequiredItem__c WHERE ItemType__c = 'Mockup' LIMIT 1];
        item.AdditionalNotes__c = 'Updated Mockup Notes';

        Test.startTest();
        List<RequiredItem__c> updatedList = RequiredItemService.getInstance().updateRequiredItems(new List<RequiredItem__c>{ item });
        List<RequiredItem__c> nullList = RequiredItemService.getInstance().updateRequiredItems(null);
        List<RequiredItem__c> emptyList = RequiredItemService.getInstance().updateRequiredItems(new List<RequiredItem__c>());
        Test.stopTest();

        RequiredItem__c refreshed = [SELECT AdditionalNotes__c FROM RequiredItem__c WHERE Id = :item.Id];
        System.assertEquals('Updated Mockup Notes', refreshed.AdditionalNotes__c, 'Notes should be updated');
        System.assertEquals(null, nullList, 'Null list input should return null');
        System.assertEquals(0, emptyList.size(), 'Empty list input should return empty list');
    }

    @isTest
    static void testUpsertRequiredItems() {
        Case c1 = [SELECT Id FROM Case WHERE Subject = 'Test Case 1' LIMIT 1];
        RequiredItem__c existingItem = [SELECT Id, AdditionalNotes__c FROM RequiredItem__c WHERE ItemType__c = 'Flyer' LIMIT 1];
        existingItem.AdditionalNotes__c = 'Upserted Flyer Notes';

        RequiredItem__c brandNewItem = new RequiredItem__c(
            Case__c = c1.Id,
            ItemType__c = 'Standee',
            Quantity__c = '3',
            AdditionalNotes__c = 'New Standee'
        );

        Test.startTest();
        List<RequiredItem__c> upsertedList = RequiredItemService.getInstance().upsertRequiredItems(
            new List<RequiredItem__c>{ existingItem, brandNewItem }
        );
        List<RequiredItem__c> nullList = RequiredItemService.getInstance().upsertRequiredItems(null);
        List<RequiredItem__c> emptyList = RequiredItemService.getInstance().upsertRequiredItems(new List<RequiredItem__c>());
        Test.stopTest();

        System.assertNotEquals(null, brandNewItem.Id, 'Brand new item should have an Id after upsert');
        RequiredItem__c refreshedFlyer = [SELECT AdditionalNotes__c FROM RequiredItem__c WHERE Id = :existingItem.Id];
        System.assertEquals('Upserted Flyer Notes', refreshedFlyer.AdditionalNotes__c, 'Flyer should be updated');
        System.assertEquals(null, nullList, 'Null list input should return null');
        System.assertEquals(0, emptyList.size(), 'Empty list input should return empty list');
    }

    @isTest
    static void testDeleteRequiredItems() {
        List<RequiredItem__c> itemsToDelete = [SELECT Id FROM RequiredItem__c];
        System.assert(!itemsToDelete.isEmpty(), 'Items should exist before delete');

        Test.startTest();
        RequiredItemService.getInstance().deleteRequiredItems(itemsToDelete);
        RequiredItemService.getInstance().deleteRequiredItems(null);
        RequiredItemService.getInstance().deleteRequiredItems(new List<RequiredItem__c>());
        Test.stopTest();

        List<RequiredItem__c> remainingItems = [SELECT Id FROM RequiredItem__c];
        System.assertEquals(0, remainingItems.size(), 'All items should have been deleted');
    }
}