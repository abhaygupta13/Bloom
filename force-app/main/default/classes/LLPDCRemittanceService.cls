/***
Class       : LLPDCRemittanceService
Author      : Rushikesh Jadhav
Description : Service class for LLPDCRemittance__c object operations following Bloom's Enterprise Service Layer pattern
TestClass   : LLPDCRemittanceServiceTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version              Date                Details
1.      1.0                  14/10/2026          Initial Version
****************************************************************************************************************/
public inherited sharing class LLPDCRemittanceService {
    
    private static LLPDCRemittanceService instance;
    
    private LLPDCRemittanceService() {
        
    }
    
    public static LLPDCRemittanceService getInstance() {
        if (instance == null) {
            instance = new LLPDCRemittanceService();
        }
        return instance;
    }
    
    /**
     * @Description Fetches all remittance records for a given Leasing Order Id
     */
    public List<LLPDCRemittance__c> getRemittancesByLeasingOrderId(Id leasingOrderId) {
        if (leasingOrderId == null) {
            return new List<LLPDCRemittance__c>();
        }
        return [
            SELECT Id, Name, LeasingOrder__c, ChequeNumber__c, ChequeDate__c, Amount__c, 
                   BankName__c, Status__c, PaymentPlanSchedule__c 
            FROM LLPDCRemittance__c 
            WHERE LeasingOrder__c = :leasingOrderId
        ];
    }
    
    /**
     * @Description Checks if all remittance records exist and are filled for a given Leasing Order Id
     */
    public Boolean hasRemittances(Id leasingOrderId) {
        if (leasingOrderId == null) {
            return false;
        }
        return validateAllChequesRemitted(leasingOrderId) == null;
    }

    /**
     * @Description Validates that all cheque data is filled in for a given Leasing Order.
     * Verifies that every scheduled cheque (PaymentPlanSchedule__c) has an associated LLPDCRemittance__c with Cheque Number filled in.
     * Returns null if all cheques are validly remitted, or an actionable error message if not.
     */
    public String validateAllChequesRemitted(Id leasingOrderId) {
        if (leasingOrderId == null) {
            return null;
        }

        // 1. Fetch all payment plan schedules for this Leasing Order
        List<PaymentPlanSchedule__c> schedules = [
            SELECT Id, Name, Amount__c, Schedule_End_Date__c 
            FROM PaymentPlanSchedule__c 
            WHERE LeasingOrder__c = :leasingOrderId
        ];

        // 2. Fetch all remittance records for this Leasing Order
        List<LLPDCRemittance__c> remittances = [
            SELECT Id, ChequeNumber__c, ChequeDate__c, Amount__c, BankName__c, PaymentPlanSchedule__c 
            FROM LLPDCRemittance__c 
            WHERE LeasingOrder__c = :leasingOrderId
        ];

        // 3. Filter valid remittances that have Cheque Number filled in
        List<LLPDCRemittance__c> validRemittances = new List<LLPDCRemittance__c>();
        Set<Id> taggedScheduleIds = new Set<Id>();
        for (LLPDCRemittance__c rem : remittances) {
            if (String.isNotBlank(rem.ChequeNumber__c)) {
                validRemittances.add(rem);
                if (rem.PaymentPlanSchedule__c != null) {
                    taggedScheduleIds.add(rem.PaymentPlanSchedule__c);
                }
            }
        }

        // Scenario A: No remittance records or no cheque numbers entered
        if (validRemittances.isEmpty()) {
            return 'Please add and fill Landlord Cheque Remittance details before creating the Finance Task.';
        }

        // Scenario B: Payment plan schedules exist, verify all schedules are covered
        if (!schedules.isEmpty()) {
            Integer totalSchedules = schedules.size();
            Integer coveredCount = taggedScheduleIds.size();

            // If not all schedules have tagged remittances AND total valid remittances < total schedules
            if (coveredCount < totalSchedules && validRemittances.size() < totalSchedules) {
                Integer filledCount = Math.max(coveredCount, validRemittances.size());
                return 'Please fill Landlord Cheque Remittance details for all cheques (' + filledCount + ' of ' + totalSchedules + ' filled) before creating the Finance Task.';
            }
        }

        return null;
    }
    
    /**
     * @Description Bulkified method to fetch remittance records for multiple Leasing Order Ids
     */
    public List<LLPDCRemittance__c> getRemittancesByLeasingOrderIds(Set<Id> leasingOrderIds) {
        if (leasingOrderIds == null || leasingOrderIds.isEmpty()) {
            return new List<LLPDCRemittance__c>();
        }
        return [
            SELECT Id, Name, LeasingOrder__c, ChequeNumber__c, ChequeDate__c, Amount__c, 
                   BankName__c, Status__c, PaymentPlanSchedule__c 
            FROM LLPDCRemittance__c 
            WHERE LeasingOrder__c IN :leasingOrderIds
        ];
    }
}