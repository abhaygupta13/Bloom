/*
****************************************************************************************************
@Author : EaglesDev
@CreatedDate : 9th Nov 2024
@Description :  BuildingSection Service class
Modification Log   :
Version       Author     			Date             		Comment                                                                       
1.0           EaglesDev   			09-11-2024              Initial draft 
2.0           Abhay Gupta           20-10-2026				Added method to fetch Building Section via Project Id ad aligned the class
****************************************************************************************************
*/

public inherited sharing class BuildingSectionService {
    private static BuildingSectionService instance;
    
    public BuildingSectionService() { 
    }
    
    public static BuildingSectionService getInstance() { 
        if(instance == null) {
            instance = new BuildingSectionService();
        }
        return instance;
    }
    
    public List<BuildingSection__c> getBuildingSectionsByProjectId(Id projectId) {
        return [SELECT Id, Name FROM BuildingSection__c WHERE Project__c = :projectId ORDER BY Name];
    }
    
    public List<BuildingSection__c> getBuildingsByProject(String projectName) {
        return [select Name,Project__r.City__c from BuildingSection__c where Project__c=:projectName AND isEnabledMIP__c=true];
    }

    public List<BuildingSection__c> getBuildingsByProject(String projectName, Boolean isEnableMIP) {
        String query = 'select Name,Project__r.City__c from BuildingSection__c where Project__c=:projectName';

        if(isEnableMIP != null && isEnableMIP) {
            query += ' AND isEnabledMIP__c = true';
        }
        return Database.query(query);
    }

    public List<BuildingSection__c> getBuildingSectionWithBankDetailsByProjectId(String projectId) {
        return [SELECT Id, Name, Primary_Account_Installment__r.BankNameCorporate__c, Primary_Account_Installment__r.BeneficiaryNameCorporate__c,
                		Primary_Account_Installment__r.AccountNumberCorporate__c, Primary_Account_Installment__r.IBANNoCorporate__c, Primary_Account_Installment__r.SwiftCodeCorporate__c
                FROM BuildingSection__c WHERE Project__c =: projectId
               ];
    }
    
    public List<BuildingSection__c> getBuildingSectionWithAllBankDetailsById(Id buildingSectionId) {
        return [SELECT Id, Name,
                		Primary_Account_Installment__r.BankNameCorporate__c, Primary_Account_Installment__r.BeneficiaryNameCorporate__c,
                		Primary_Account_Installment__r.AccountNumberCorporate__c, Primary_Account_Installment__r.IBANNoCorporate__c, Primary_Account_Installment__r.SwiftCodeCorporate__c,
                		HandoverAccountInstallment__r.BankNameCorporate__c, HandoverAccountInstallment__r.BeneficiaryNameCorporate__c,
                		HandoverAccountInstallment__r.AccountNumberCorporate__c, HandoverAccountInstallment__r.IBANNoCorporate__c, HandoverAccountInstallment__r.SwiftCodeCorporate__c,
                		PHPPAccountInstallment__r.BankNameCorporate__c, PHPPAccountInstallment__r.BeneficiaryNameCorporate__c,
                		PHPPAccountInstallment__r.AccountNumberCorporate__c, PHPPAccountInstallment__r.IBANNoCorporate__c, PHPPAccountInstallment__r.SwiftCodeCorporate__c,
                		BounceChequeAccount__r.BankNameCorporate__c, BounceChequeAccount__r.BeneficiaryNameCorporate__c,
                		BounceChequeAccount__r.AccountNumberCorporate__c, BounceChequeAccount__r.IBANNoCorporate__c, BounceChequeAccount__r.SwiftCodeCorporate__c,
                		Primary_Account_ADM_Charges__r.BankNameCorporate__c, Primary_Account_ADM_Charges__r.BeneficiaryNameCorporate__c,
                		Primary_Account_ADM_Charges__r.AccountNumberCorporate__c, Primary_Account_ADM_Charges__r.IBANNoCorporate__c, Primary_Account_ADM_Charges__r.SwiftCodeCorporate__c
                FROM BuildingSection__c WHERE Id =: buildingSectionId
               ];
    }
}