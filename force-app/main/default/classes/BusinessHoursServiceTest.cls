/*****************************************************************************************
Class       : BusinessHoursServiceTest
Author      : Dhanraj Poojary
Description : Test class for BusinessHoursService
Created Date: 26 MAR 2025
*****************************************************************************************/
@isTest
private class BusinessHoursServiceTest {
    @isTest
    static void testGetNextBusinessDate() {
        // Query an existing Business Hours record
        BusinessHours testBusinessHours = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        
        // Call method under test
        BusinessHoursService service = BusinessHoursService.getInstance();
        Test.startTest();
        Date nextBusinessDate = service.getNextBusinessDate(testBusinessHours.Id,System.now());
        List<BusinessHours> bHours = service.getBusinessHoursByIds(new Set<Id>{testBusinessHours.Id});
        Test.stopTest();
    }
    //Shruti
    @isTest
    static void testPastBusinessDate() {
        // Query an existing Business Hours record
        BusinessHours testBusinessHours = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        // Call method under test
        BusinessHoursService service = BusinessHoursService.getInstance();
        Test.startTest();
        DateTime checkDate = service.getPastBusinessDate(testBusinessHours.Id, System.Now(), 2);
        Test.stopTest();
    }
    //Shruti
    @isTest
    static void testBusinessHoursByName() {
        
        // Call method under test
        BusinessHoursService service = BusinessHoursService.getInstance();
        Test.startTest();
        List<BusinessHours> bHours = service.getBusinessHoursByName('BloomBrokerBusinessHours');
        Test.stopTest();
    }
    //prashant
     @isTest
    static void testCalculateWorkingDaysSpent() {
        
        BusinessHours testBusinessHours = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        BusinessHoursService service = BusinessHoursService.getInstance();
        
        Datetime startDT = Datetime.now();
        Datetime endDT = BusinessHours.add(testBusinessHours.Id, startDT, 9 * 60 * 60 * 1000L);
        
        Test.startTest();
        Integer workingDays = service.calculateWorkingDaysSpent(testBusinessHours.Id, startDT, endDT, 9);
        Integer nullResult = service.calculateWorkingDaysSpent(null, null, null, 9);
        Test.stopTest();
        
        System.assertEquals(1, workingDays);
        System.assertEquals(0, nullResult);
    }

    @isTest
    static void testLeadSLABusinessHourMethods() {
        BusinessHours testBusinessHours = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        BusinessHoursService service = BusinessHoursService.getInstance();
        Datetime slaDateTime = BusinessHours.add(testBusinessHours.Id, Datetime.now(), 3 * 60 * 60 * 1000L);

        Test.startTest();
        Map<Id, Datetime> endOfDayMap = service.getEndOfDayByBusinessHoursIds(new Set<Id>{testBusinessHours.Id});
        Map<Id, Datetime> emptyMap = service.getEndOfDayByBusinessHoursIds(new Set<Id>());
        Datetime reminderTime = service.getBusinessReminderTime(testBusinessHours.Id, slaDateTime, -1);
        Datetime nullReminder = service.getBusinessReminderTime(null, slaDateTime, -1);
        Boolean exceeded = service.hasExceededNoOfHour(testBusinessHours.Id, Datetime.now().addDays(-10), 1);
        Boolean notExceeded = service.hasExceededNoOfHour(null, Datetime.now(), 1);
        Test.stopTest();

        System.assert(emptyMap.isEmpty(), 'Empty input should return empty map');
        System.assertNotEquals(null, reminderTime, 'Reminder time should be calculated');
        System.assertEquals(null, nullReminder, 'Reminder time should be null without Business Hours');
        System.assertEquals(true, exceeded, 'Ten days ago should exceed one business hour');
        System.assertEquals(false, notExceeded, 'Should be false without Business Hours');
    }
}