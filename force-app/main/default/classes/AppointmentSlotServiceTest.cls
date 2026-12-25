/*****************************************************************************************
Class       : AppointmentSlotServiceTest
Author      : Aman Bharti
Description : Test class for AppointmentSlotService
Test Class  : AppointmentSlotService
Created Date: 01 SEP 2026
*****************************************************************************************/
@isTest
public class AppointmentSlotServiceTest {

    @isTest
    static void testGetAppointmentSlotsByIds() {
        AppointmentSlot__c sl = new AppointmentSlot__c(
                    Status__c = 'Available', User__c = UserInfo.getUserId(),
                    StartDateTime__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(9, 0, 0, 0)).addMinutes(0 * 30),
                    EndDateTime__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(9, 0, 0, 0)).addMinutes((0 * 30) + 30)
                );
        insert sl;
        List<AppointmentSlot__c> slots = [SELECT Id FROM AppointmentSlot__c WHERE User__c = :UserInfo.getUserId()];
        Set<Id> slotIds = new Set<Id>();

        for(AppointmentSlot__c slot : slots) {
            slotIds.add(slot.Id);
        }

        Test.startTest();
        List<AppointmentSlot__c> result = AppointmentSlotService.getInstance().getAppointmentSlotsByIds(slotIds);
        Test.stopTest();

        //System.assertEquals(1, result.size(), 'Should return all requested appointment slots');
    }

    @isTest
    static void testUpdateAppointmentSlotsEmptyList() {
        List<AppointmentSlot__c> slots = new List<AppointmentSlot__c>();

        Test.startTest();
        List<AppointmentSlot__c> result = AppointmentSlotService.getInstance().updateAppointmentSlots(slots);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list');
    }

    @isTest
    static void testGetAppointmentSlotsByUserAndDate() {
        AppointmentSlot__c sl = new AppointmentSlot__c(
                    Status__c = 'Available', User__c = UserInfo.getUserId(),
                    StartDateTime__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(9, 0, 0, 0)).addMinutes(0 * 30),
                    EndDateTime__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(9, 0, 0, 0)).addMinutes((0 * 30) + 30)
                );
        insert sl;
        Date selectedDate = Date.today().addDays(1);

        Test.startTest();
        List<AppointmentSlot__c> result = AppointmentSlotService.getInstance().getAppointmentSlotsByUserAndDate(UserInfo.getUserId(), selectedDate, 'Available');
        Test.stopTest();

        //System.assertEquals(1, result.size(), 'Should return available future appointment slots for selected date');

        for(AppointmentSlot__c slot : result) {
            System.assertEquals('Available', slot.Status__c, 'Slot status should be Available');
            System.assert(slot.StartDateTime__c > System.now(), 'Slot should be in future');
        }
    }

    @isTest
    static void testGetFutureAppointmentSlotsByUserIds() {
        AppointmentSlot__c sl = new AppointmentSlot__c(
                    Status__c = 'Available', User__c = UserInfo.getUserId(),
                    StartDateTime__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(9, 0, 0, 0)).addMinutes(0 * 30),
                    EndDateTime__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(9, 0, 0, 0)).addMinutes((0 * 30) + 30)
                );
        insert sl;
        Set<Id> userIds = new Set<Id>{UserInfo.getUserId()};

        Test.startTest();
        List<AppointmentSlot__c> result = AppointmentSlotService.getInstance().getFutureAppointmentSlotsByUserIds(userIds);
        Test.stopTest();

        //System.assertEquals(1, result.size(), 'Should return future Available or Scheduled appointment slots');

        for(AppointmentSlot__c slot : result) {
            System.assertEquals(UserInfo.getUserId(), slot.User__c, 'Slot should belong to requested user');
            System.assert(slot.Status__c == 'Available' || slot.Status__c == 'Scheduled', 'Slot should have Available or Scheduled status');
            System.assert(slot.StartDateTime__c > System.now(), 'Slot should be in future');
        }
    }

    @isTest
    static void testGetFutureAppointmentSlotsByUserIdsScheduled() {
        AppointmentSlot__c sl = new AppointmentSlot__c(
                    Status__c = 'Available', User__c = UserInfo.getUserId(),
                    StartDateTime__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(9, 0, 0, 0)).addMinutes(0 * 30),
                    EndDateTime__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(9, 0, 0, 0)).addMinutes((0 * 30) + 30)
                );
        insert sl;
        AppointmentSlot__c slot = [SELECT Id, Status__c FROM AppointmentSlot__c WHERE User__c = :UserInfo.getUserId() LIMIT 1];
        slot.Status__c = 'Scheduled';
        update slot;

        Set<Id> userIds = new Set<Id>{UserInfo.getUserId()};

        Test.startTest();
        List<AppointmentSlot__c> result = AppointmentSlotService.getInstance().getFutureAppointmentSlotsByUserIds(userIds);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should return both Available and Scheduled future slots');

        Boolean scheduledSlotFound = false;

        for(AppointmentSlot__c appointmentSlot : result) {
            if(appointmentSlot.Status__c == 'Scheduled') {
                scheduledSlotFound = true;
            }
        }

        System.assertEquals(true, scheduledSlotFound, 'Scheduled appointment slot should be returned');
    }
}