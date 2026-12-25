/*****************************************************************************************
Class       : CaseService
Author      : Sonali
Description : Case service class
test Class: CaseServiceTest
Created Date: 26 Feb 2025
*****************************************************************************************/
public inherited sharing  class CaseInstallmentService { 
    
    private static CaseInstallmentService instance;
    
    private CaseInstallmentService() {
        
    }
    
    public static CaseInstallmentService getInstance() { 
        if(instance == null) {
            instance = new CaseInstallmentService();
        }
        return instance;
    }
    public List<CaseInstallment__c> getCaseInstallments(Id caseId) { 
        return [SELECT Id, NewInstallmentDate__c,InstallmentDate__c, Installment__r.Type__c,
                Installment__r.InstallmentDate__c
                FROM CaseInstallment__c 
                WHERE Case__c = :caseId 
                AND NewInstallmentDate__c != NULL];
    }
    
    public List<CaseInstallment__c> getPHPPCaseInstallments(Set<Id> eligibleCaseIds) { 
        return [SELECT Id, NewInstallmentDate__c,InstallmentDate__c, Installment__r.Type__c
                FROM CaseInstallment__c 
                WHERE Case__c IN :eligibleCaseIds
                AND NewInstallmentDate__c != NULL
                AND Installment__r.Type__c = 'Post Handover Installment'];
    }
    public List<CaseInstallment__c> updateCaseInstallments(List<CaseInstallment__c> caseInsList){ 
        if(caseInsList != NULL && !caseInsList.isEmpty()){
            update caseInsList;
        }
        return caseInsList; 
    }   
     public List<CaseInstallment__c> insertCaseInstallments(List<CaseInstallment__c> caseInsList){
        if(caseInsList != NULL && !caseInsList.isEmpty()){
            insert caseInsList;
        }
        return caseInsList;
    }
    public List<CaseInstallment__c> getInstallmentsToBeDeposited (Id caseId) {
         return [
        SELECT Id
        FROM CaseInstallment__c
        WHERE Case__c = :caseId
        AND Installment_to_be_Deposited__c = true
        LIMIT 1
         ];}
}