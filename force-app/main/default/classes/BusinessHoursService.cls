/*****************************************************************************************
Class       : BusinessHoursService
Author      : Dhanraj Poojary
Description : BusinessHours service class
Created Date: 26 MAR 2025
*****************************************************************************************/
public inherited sharing class BusinessHoursService {
    private static BusinessHoursService instance;
    private static final Long DEFAULT_BUSINESS_DAY_MS = 9 * 60 * 60 * 1000L; // 9 hours in ms
    
    private BusinessHoursService() {   
    }
    
    public static BusinessHoursService getInstance() { 
        if(instance == null) {
            instance = new BusinessHoursService();
        }
        return instance;
    }
    
    public Date getNextBusinessDate(Id businessHoursId, Datetime startDateTime) {
        // Find the next business start datetime after now
        Datetime startOfCurrentBusinessDay = BusinessHours.nextStartDate(businessHoursId, startDateTime);
        
        if (startOfCurrentBusinessDay == null) {
            throw new AuraHandledException('Could not find the next business start time.');
        }
        
        // Add one full business day worth of ms
        Datetime nextBusinessDateTime = BusinessHours.add(businessHoursId, startOfCurrentBusinessDay, DEFAULT_BUSINESS_DAY_MS);
        return nextBusinessDateTime.date();
    }
    
   
    public DateTime getPastBusinessDate(Id businessHoursId, Datetime startDateTime, Integer businessDaysToSubtract) {
        if (startDateTime == null || businessHoursId == null || businessDaysToSubtract == null || businessDaysToSubtract <= 0) return startDateTime;
        Long totalMsToSubtract = (Long)businessDaysToSubtract * DEFAULT_BUSINESS_DAY_MS;
        return BusinessHours.add(businessHoursId, startDateTime, -totalMsToSubtract);
    }
    
    public Boolean hasExceededNoOfHours(Id businessHoursId, Datetime targetDateTime, Integer numberOfHours) {
        if (businessHoursId == null || targetDateTime == null || numberOfHours <= 0)
            return false;
        Boolean withinBusinessHours = BusinessHours.isWithin(businessHoursId, targetDateTime);
        Long elapsedMilliseconds = DateTime.now().getTime() - targetDateTime.getTime();
        Long thresholdMilliseconds = numberOfHours * 60L * 60L * 1000L;
        
        return withinBusinessHours && elapsedMilliseconds >= thresholdMilliseconds;
    }
    /**
     * Get the list of specific Business hours from Org
     * @param name The name of the BusinessHours configuration applicable.
     * @return List of matching businesshours records.
     */
    public List<BusinessHours> getBusinessHoursByName(String developerName) {
        Id businessHoursId = MetadataService.getInstance().getAppSettingTextValue(developerName);
        List<BusinessHours> businessHoursList;
        if(String.isNotBlank(developerName)){
            businessHoursList =  [SELECT Id FROM BusinessHours WHERE Id =: businessHoursId LIMIT 1];
        }
        return businessHoursList;
        
    }
    public List<BusinessHours> getBusinessHoursByIds(Set<id> businessHourIds) {
        if(businessHourIds == null || businessHourIds.isEmpty()) {
            return  new List<BusinessHours>(); 
        }
        return [SELECT Id, Name, TimeZoneSidKey, MondayEndTime, TuesdayEndTime, WednesdayEndTime, ThursdayEndTime, FridayEndTime, SaturdayEndTime, SundayEndTime FROM BusinessHours WHERE Id IN :businessHourIds];
    }
    
     /** 
 * Calculates elapsed business days between two DateTimes.
 * @param businessHoursId Business Hours Id
 * @param startDateTime Start DateTime
 * @param endDateTime End DateTime
 * @return Business days (9 business hours = 1 day)         
 */
    
    public Integer calculateWorkingDaysSpent(Id businessHoursId, Datetime startDateTime, Datetime endDateTime, Integer workingHoursInDay) {
        
        if (businessHoursId == null || startDateTime == null || endDateTime == null) {
            return 0;
        }
        
        Long businessMilliseconds = BusinessHours.diff(businessHoursId, startDateTime, endDateTime);
        Decimal businessHours = Decimal.valueOf(businessMilliseconds) / (1000 * 60 * 60);
        Decimal businessDays = businessHours / workingHoursInDay;
        
        return Integer.valueOf(businessDays.setScale(0));
    }

    public Boolean hasExceededNoOfHour(Id businessHoursId, Datetime targetDateTime, Integer numberOfHours) {
        if (businessHoursId == null || targetDateTime == null || numberOfHours <= 0) {
            return false;
        }
        Long thresholdMilliseconds = numberOfHours * 60L * 60L * 1000L;
        Long businessMilliseconds = BusinessHours.diff(businessHoursId, targetDateTime, Datetime.now());
        return businessMilliseconds >= thresholdMilliseconds;
    }

    public Map<Id, Datetime> getEndOfDayByBusinessHoursIds(Set<Id> busHourIds) {
        Map<Id, Datetime> busHoursIdToEndOfDayMap = new Map<Id, Datetime>();
        
        if(busHourIds != null && !busHourIds.isEmpty()) {
            List<BusinessHours> busHoursList = getBusinessHoursByIds(busHourIds);
            Integer day = Date.today().toStartOfWeek().daysBetween(Date.today()) + 1;
            for(BusinessHours busHour: busHoursList){
                Time endTime;
                switch on day {
                    when 1 { endTime = busHour.SundayEndTime; }
                    when 2 { endTime = busHour.MondayEndTime; }
                    when 3 { endTime = busHour.TuesdayEndTime; }
                    when 4 { endTime = busHour.WednesdayEndTime; }
                    when 5 { endTime = busHour.ThursdayEndTime; }
                    when 6 { endTime = busHour.FridayEndTime; }
                    when 7 { endTime = busHour.SaturdayEndTime; }
                }
                if(endTime != null) {
                    busHoursIdToEndOfDayMap.put(busHour.Id, Datetime.newInstance(Date.today(), endTime));
                }
            }
        }
        return busHoursIdToEndOfDayMap;
    }

    public Datetime getBusinessReminderTime(Id businessHoursId, Datetime slaDateTime, Decimal reminderHours) {
        Datetime reminderTime;
        if (businessHoursId != null && slaDateTime != null && reminderHours != null) {
            Long reminderMillis = (Long)(reminderHours * 60 * 60 * 1000);
            reminderTime = BusinessHours.add(businessHoursId, slaDateTime, reminderMillis);
        }
        return reminderTime;
    }

}