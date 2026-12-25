/*
****************************************************************************************
Class              : SalesOfferService
Author             : Biswajeet
Created Date       : 29 AUG 2024
Modification Log   :
Version      Date             Author                Details
1.0          29AUG2024        Biswajeet             Initial Version 
2.0			 20OCT2026		  Abhay Gupta           Added methods for Sales Offer, Sales Offer Payment Plan and Sales Offer Unit
*****************************************************************************************
*/
public class SalesOfferService {
    private static SalesOfferService instance;
    
    private SalesOfferService() {
    }
    
    public static SalesOfferService getInstance() { 
        if(instance == null) {
            instance = new SalesOfferService();
        }
        return instance;
    }
    
    public SalesOffer__c getSalesOfferById(Id recordId) {
        return [SELECT Id, Name, CustomerFirstName__c, CustomerLastName__c, CustomerEmail__c
                FROM SalesOffer__c WHERE Id = :recordId];
    }

    public List<SalesOffer__c> getSalesOffersByIds(Set<Id> recordIds) {
        return [SELECT Id, Name, CustomerFirstName__c, CustomerLastName__c, CustomerEmail__c, Unit__c
                FROM SalesOffer__c WHERE Id IN :recordIds];
    }
    
    public SalesOffer__c insertSalesOffer(SalesOffer__c objSalesOffer) {
        if(objSalesOffer != NULL ){
            objSalesOffer = insertSalesOffers(new List<SalesOffer__c>{objSalesOffer})[0];
        }
        return objSalesOffer;
    }
    
    public List<SalesOffer__c> insertSalesOffers(List<SalesOffer__c> salesOfferList) {
        if(salesOfferList != NULL && !salesOfferList.isEmpty()){
            insert salesOfferList;
        }
        return salesOfferList;
    }

    public List<SalesOfferPaymentPlan__c> insertSalesOfferPaymentPlans(List<SalesOfferPaymentPlan__c> salesOfferPaymentPlanList) {
        if(salesOfferPaymentPlanList != null && !salesOfferPaymentPlanList.isEmpty()) {
            insert salesOfferPaymentPlanList;
        }
        return salesOfferPaymentPlanList;
    }

    public List<SalesOfferUnit__c> insertSalesOfferUnits(List<SalesOfferUnit__c> salesOfferUnits) {
        if(salesOfferUnits != null && !salesOfferUnits.isEmpty()) {
            insert salesOfferUnits;
        }
        return salesOfferUnits;
    }

    public List<SalesOfferUnit__c> getSalesOfferUnitsByIds(Set<Id> recordIds) {
        return [SELECT Id, Name, SalesOffer__c, SalesOffer__r.CustomerEmail__c, Unit__c, PriceType__c FROM SalesOfferUnit__c WHERE Id IN :recordIds];
    }
}