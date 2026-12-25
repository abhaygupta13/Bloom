/*****************************************************************************************
Class       : AppointmentSlotTriggerHelperTest
Author      : Aman Bharti
Description : Test class for AppointmentSlotTriggerHelper
Created Date: 02 OCT 2026
*****************************************************************************************/
@isTest
public class AppointmentSlotTriggerHelperTest {

    private static final Date SLOT_DATE = Date.today().addDays(1);

    @testSetup
    private static void testData() {
        User secondUser = TestDataFactory.createUser([SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1].Id, 'slotuser@test.com', 'slotuser' + System.currentTimeMillis() + '@test.com', 'Slot', 'User');
        insert secondUser;

        insert new List<AppointmentSlot__c>{
            buildSlot(UserInfo.getUserId(), 9, 0, 10, 0, 'Available'),
            buildSlot(UserInfo.getUserId(), 10, 0, 11, 0, 'Available'),
            buildSlot(UserInfo.getUserId(), 14, 0, 15, 0, 'Cancelled')
        };
    }

    private static AppointmentSlot__c buildSlot(Id userId, Integer startHour, Integer startMinute, Integer endHour, Integer endMinute, String status) {
        return new AppointmentSlot__c(
            User__c = userId,
            Status__c = status,
            StartDateTime__c = DateTime.newInstance(SLOT_DATE, Time.newInstance(startHour, startMinute, 0, 0)),
            EndDateTime__c = DateTime.newInstance(SLOT_DATE, Time.newInstance(endHour, endMinute, 0, 0))
        );
    }

    private static AppointmentSlot__c getSlotByStartHour(Integer startHour) {
        DateTime startDateTime = DateTime.newInstance(SLOT_DATE, Time.newInstance(startHour, 0, 0, 0));
        return [SELECT Id, User__c, Status__c, StartDateTime__c, EndDateTime__c FROM AppointmentSlot__c WHERE User__c = :UserInfo.getUserId() AND StartDateTime__c = :startDateTime LIMIT 1];
    }

    @isTest
    static void testInsertOverlappingExistingSlotIsBlocked() {
        Test.startTest();
        Database.SaveResult result = Database.insert(buildSlot(UserInfo.getUserId(), 9, 30, 10, 30, 'Available'), false);
        Test.stopTest();
        System.assert(!result.isSuccess(), 'Slot overlapping an existing slot should be blocked');
    }

    @isTest
    static void testInsertDuplicateSlotIsBlocked() {
        Test.startTest();
        Database.SaveResult result = Database.insert(buildSlot(UserInfo.getUserId(), 9, 0, 10, 0, 'Available'), false);
        Test.stopTest();
        System.assert(!result.isSuccess(), 'Exact duplicate slot should be blocked');
    }

    @isTest
    static void testInsertBackToBackSlotIsAllowed() {
        Test.startTest();
        Database.SaveResult result = Database.insert(buildSlot(UserInfo.getUserId(), 11, 0, 12, 0, 'Available'), false);
        Test.stopTest();
        System.assert(result.isSuccess(), 'Slot starting when another ends should be allowed');
    }

    @isTest
    static void testInsertSameTimeForDifferentUserIsAllowed() {
        User secondUser = [SELECT Id FROM User WHERE Email = 'slotuser@test.com' LIMIT 1];
        Test.startTest();
        Database.SaveResult result = Database.insert(buildSlot(secondUser.Id, 9, 0, 10, 0, 'Available'), false);
        Test.stopTest();
        System.assert(result.isSuccess(), 'Same time slot for a different user should be allowed');
    }

    @isTest
    static void testInsertOverlappingSlotsInSameBatchIsBlocked() {
        Test.startTest();
        List<Database.SaveResult> results = Database.insert(new List<AppointmentSlot__c>{
            buildSlot(UserInfo.getUserId(), 16, 0, 17, 0, 'Available'),
            buildSlot(UserInfo.getUserId(), 16, 30, 17, 30, 'Available')
        }, false);
        Test.stopTest();
        System.assert(results[0].isSuccess(), 'First slot in the batch should be saved');
        System.assert(!results[1].isSuccess(), 'Second slot overlapping the first in the same batch should be blocked');
    }

    @isTest
    static void testInsertEndBeforeStartIsBlocked() {
        Test.startTest();
        Database.SaveResult result = Database.insert(buildSlot(UserInfo.getUserId(), 18, 0, 17, 0, 'Available'), false);
        Test.stopTest();
        System.assert(!result.isSuccess(), 'Slot with End before Start should be blocked');
    }

    @isTest
    static void testUpdateIntoOverlapIsBlocked() {
        AppointmentSlot__c slot = getSlotByStartHour(10);
        slot.StartDateTime__c = slot.StartDateTime__c.addMinutes(-30);
        Test.startTest();
        Database.SaveResult result = Database.update(slot, false);
        Test.stopTest();
        System.assert(!result.isSuccess(), 'Updating a slot into an overlap should be blocked');
    }

    @isTest
    static void testUpdateTwoSlotsToSameTimeInSameBatchIsBlocked() {
        AppointmentSlot__c firstSlot = getSlotByStartHour(9);
        AppointmentSlot__c secondSlot = getSlotByStartHour(10);
        DateTime newStart = DateTime.newInstance(SLOT_DATE, Time.newInstance(19, 0, 0, 0));
        firstSlot.StartDateTime__c = newStart;
        firstSlot.EndDateTime__c = newStart.addHours(1);
        secondSlot.StartDateTime__c = newStart;
        secondSlot.EndDateTime__c = newStart.addHours(1);
        Test.startTest();
        List<Database.SaveResult> results = Database.update(new List<AppointmentSlot__c>{ firstSlot, secondSlot }, false);
        Test.stopTest();
        System.assert(results[0].isSuccess(), 'First moved slot should be saved');
        System.assert(!results[1].isSuccess(), 'Second slot moved to the same time in the same batch should be blocked');
    }

    @isTest
    static void testStatusOnlyUpdateIsAllowed() {
        AppointmentSlot__c slot = getSlotByStartHour(9);
        slot.Status__c = 'Scheduled';
        Test.startTest();
        Database.SaveResult result = Database.update(slot, false);
        Test.stopTest();
        System.assert(result.isSuccess(), 'Status only update should not run overlap validation');
        delete slot;
    }
}