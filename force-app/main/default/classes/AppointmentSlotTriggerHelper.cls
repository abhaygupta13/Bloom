/***
Class       : AppointmentSlotTriggerHelper
Author      : Vishwas Kumar
Description : Validates Appointment Slots to prevent overlapping slots for the same user.
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  Version         Date            Details
1.      V1.0            01/10/2026      Initial Version
***************************************************************************************************************
*/

public without sharing class AppointmentSlotTriggerHelper {
    
    private static final String OVERLAP_ERROR_MSG = 'An overlapping appointment slot already exists for this user.';
    private static final String INVALID_RANGE_ERROR_MSG = 'End Date & Time must be after Start Date & Time.';
    private static final String PAST_DATE_TIME_ERROR_MSG = 'Appointment slot Start Date & Time and End Date & Time must be in the future.';
    
    /**
* @description Validates newly created AppointmentSlot__c records before insert.
* @param newAppointmentSlots List of AppointmentSlot__c records being inserted.
*/
    public static void handleBeforeInsert(List<AppointmentSlot__c> newAppointmentSlots) {
        List<AppointmentSlot__c> appointmentSlotsToValidate = new List<AppointmentSlot__c>();
        Set<Id> userIds = new Set<Id>();
        
        for(AppointmentSlot__c appointmentSlot : newAppointmentSlots) {
            if(appointmentSlot.User__c != null && appointmentSlot.User__c.getSObjectType() == User.SObjectType && appointmentSlot.StartDateTime__c != null && appointmentSlot.EndDateTime__c != null) {
                if(appointmentSlot.StartDateTime__c < System.now() || appointmentSlot.EndDateTime__c < System.now()) {
                    appointmentSlot.addError(PAST_DATE_TIME_ERROR_MSG);
                } else if(appointmentSlot.EndDateTime__c <= appointmentSlot.StartDateTime__c) {
                    appointmentSlot.addError(INVALID_RANGE_ERROR_MSG);
                } else {
                    appointmentSlotsToValidate.add(appointmentSlot);
                    userIds.add(appointmentSlot.User__c);
                }
            }
        }
        
        if(!appointmentSlotsToValidate.isEmpty()) {
            validateOverlappingSlots(appointmentSlotsToValidate, userIds);
        }
    }
    
    /**
* @description Validates AppointmentSlot__c records before update when the User, Start Date & Time, or End Date & Time is changed.
* @param newAppointmentSlots List of AppointmentSlot__c records being updated.
* @param oldAppointmentSlotMap Map containing the previous values of the AppointmentSlot__c records.
*/
    public static void handleBeforeUpdate(List<AppointmentSlot__c> newAppointmentSlots, Map<Id, AppointmentSlot__c> oldAppointmentSlotMap) {
        List<AppointmentSlot__c> appointmentSlotsToValidate = new List<AppointmentSlot__c>();
        Set<Id> userIds = new Set<Id>();
        
        for(AppointmentSlot__c newAppointmentSlot : newAppointmentSlots) {
            AppointmentSlot__c oldAppointmentSlot = oldAppointmentSlotMap.get(newAppointmentSlot.Id);
            
            if(oldAppointmentSlot != null && (newAppointmentSlot.User__c != oldAppointmentSlot.User__c || newAppointmentSlot.StartDateTime__c != oldAppointmentSlot.StartDateTime__c || newAppointmentSlot.EndDateTime__c != oldAppointmentSlot.EndDateTime__c)) {
                
                if(newAppointmentSlot.User__c != null && newAppointmentSlot.User__c.getSObjectType() == User.SObjectType && newAppointmentSlot.StartDateTime__c != null && newAppointmentSlot.EndDateTime__c != null) {
                    if(newAppointmentSlot.StartDateTime__c < System.now() || newAppointmentSlot.EndDateTime__c < System.now()) {
                        newAppointmentSlot.addError(PAST_DATE_TIME_ERROR_MSG);
                    } else if(newAppointmentSlot.EndDateTime__c <= newAppointmentSlot.StartDateTime__c) {
                        newAppointmentSlot.addError(INVALID_RANGE_ERROR_MSG);
                    } else {
                        appointmentSlotsToValidate.add(newAppointmentSlot);
                        userIds.add(newAppointmentSlot.User__c);
                    }
                }
            }
        }
        
        if(!appointmentSlotsToValidate.isEmpty()) {
            validateOverlappingSlots(appointmentSlotsToValidate, userIds);
        }
    }
    
    /**
* @description Validates AppointmentSlot__c records before insert or update.
*  Prevents creation or modification of appointment slots when the Start Date & Time or End Date & Time is in the past, when the End Date & Time is not after the
*  Start Date & Time, or when the slot overlaps an existing appointment slot or another appointment slot within the same transaction for the same user.
*
* @param newAppointmentSlots List of AppointmentSlot__c records to validate.
*/
    private static void validateOverlappingSlots(List<AppointmentSlot__c> appointmentSlotsToValidate, Set<Id> userIds) {
        Map<Id, List<AppointmentSlot__c>> userIdVsExistingAppointmentSlotsMap = getExistingAppointmentSlotsByUserIdMap(AppointmentSlotService.getInstance().getFutureAppointmentSlotsByUserIds(userIds));
        List<AppointmentSlot__c> priorBatchAppointmentSlots = new List<AppointmentSlot__c>();
        
        for(AppointmentSlot__c currentAppointmentSlot : appointmentSlotsToValidate) {
            
            if(userIdVsExistingAppointmentSlotsMap.containsKey(currentAppointmentSlot.User__c)) {
                for(AppointmentSlot__c existingAppointmentSlot : userIdVsExistingAppointmentSlotsMap.get(currentAppointmentSlot.User__c)) {
                    if(currentAppointmentSlot.StartDateTime__c < existingAppointmentSlot.EndDateTime__c && currentAppointmentSlot.EndDateTime__c > existingAppointmentSlot.StartDateTime__c) {
                        currentAppointmentSlot.addError(OVERLAP_ERROR_MSG);
                        break;
                    }
                }
            }
            
            for(AppointmentSlot__c priorBatchAppointmentSlot : priorBatchAppointmentSlots) {
                if(currentAppointmentSlot.User__c == priorBatchAppointmentSlot.User__c && currentAppointmentSlot.StartDateTime__c < priorBatchAppointmentSlot.EndDateTime__c && currentAppointmentSlot.EndDateTime__c > priorBatchAppointmentSlot.StartDateTime__c) {
                    currentAppointmentSlot.addError(OVERLAP_ERROR_MSG);
                    break;
                }
            }
            
            priorBatchAppointmentSlots.add(currentAppointmentSlot);
        }
    }
    
    private static Map<Id, List<AppointmentSlot__c>> getExistingAppointmentSlotsByUserIdMap(List<AppointmentSlot__c> appointmentSlots) {
        Map<Id, List<AppointmentSlot__c>> userIdVsAppointmentSlotsMap = new Map<Id, List<AppointmentSlot__c>>();
        
        for(AppointmentSlot__c appointmentSlot : appointmentSlots) {
            if(!userIdVsAppointmentSlotsMap.containsKey(appointmentSlot.User__c)) {
                userIdVsAppointmentSlotsMap.put(appointmentSlot.User__c, new List<AppointmentSlot__c>());
            }
            userIdVsAppointmentSlotsMap.get(appointmentSlot.User__c).add(appointmentSlot);
        }
        
        return userIdVsAppointmentSlotsMap;
    }
}