/*****************************************************************************************
Class       : ResidentController
Author      : Aman Bharti
Description : 
test Class  : ResidentControllerTest 
Created Date: 18 DEC 2026
*****************************************************************************************/
public with sharing class ResidentController {

    /**
     * @description Sends the ANPR registration email to the Account of the given active Resident.
     * @param residentId Id of the Unit_Allocation__c (Resident) record.
     */
    @AuraEnabled
    public static void sendRegistrationEmail(Id residentId) {

        Unit_Allocation__c resident = UnitAllocationService.getInstance().getResidentById(residentId);
        validateResident(resident);

        try {
            ANPRServiceRequestHandler.getInstance().sendEmailToResidents(new Set<Id>{ resident.Account__c });
        } catch (ANPRServiceRequestHandler.ANPREmailException e) {
            throw newAuraException(e.getMessage());
        }
    }

    private static void validateResident(Unit_Allocation__c resident) {
        if (resident == null) {
            throw newAuraException('Resident not found or you do not have access to it.');
        }
        if (!resident.Active__c) {
            throw newAuraException('ANPR registration email can only be sent to an active Resident.');
        }
        if (resident.Account__c == null) {
            throw newAuraException('No Account is associated with this Resident.');
        }
    }

    private static AuraHandledException newAuraException(String message) {
        AuraHandledException ex = new AuraHandledException(message);
        ex.setMessage(message);
        return ex;
    }
}