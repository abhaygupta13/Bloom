public with sharing class NTCPdfController {
    
    public LeasingOrder__c leasingOrder { get; private set; }
    public Contact primaryContact { get; private set; }
    public Decimal fitoutDeposit { get; private set; }
    public String leaseTerm { get; private set; }
    
    public Boolean isPreliminary { get; set; }
    
    public String getPrimaryContactName() {
        return primaryContact != null ? primaryContact.Name : '';
    }
    
    public String getPrimaryPhone() {
        return primaryContact != null ? primaryContact.Phone : '';
    }
    
    public String getPrimaryMobile() {
        return primaryContact != null ? primaryContact.MobilePhone__c : '';
    }
    
    public String getPrimaryEmail() {
        return primaryContact != null ? primaryContact.Email : '';
    }
    
    public String getPrimaryDesignation() {
        return primaryContact != null ? primaryContact.Designation__c : '';
    }
    
    public NTCPdfController() {
        
        Id leasingOrderId = ApexPages.currentPage().getParameters().get('id');
        
        String pdfType = ApexPages.currentPage().getParameters().get('type');
        isPreliminary = (pdfType == 'PRE');
        
        loadLeasingOrder(leasingOrderId);
        loadPrimaryContact();
        loadFitoutDeposit();
        
        leaseTerm = calculateLeaseTerm(
            leasingOrder.LeasingStartDate__c,
            leasingOrder.LeasingEndDate__c
        );
    }
    
    /**
* Loads Leasing Order with all required fields
*/
    private void loadLeasingOrder(Id leasingOrderId) {
        
        leasingOrder = [
            
            SELECT
            
            Id,
            Name,
            LeasingOrderNumber__c,
            
            Category__c,
            SubCategory__c,
            PermittedUse__c,
            
            FitOutdays__c,
            
            LeasingStartDate__c,
            LeasingEndDate__c,
            UnitHandOverDate__c,
            
            Account__c,
            
            Account__r.Name,
            Account__r.IsPersonAccount,
            
            Account__r.BillingStreet,
            Account__r.BillingCity,
            Account__r.BillingState,
            Account__r.BillingPostalCode,
            Account__r.BillingCountry,
            
            Account__r.PersonMailingStreet,
            Account__r.PersonMailingCity,
            Account__r.PersonMailingState,
            Account__r.PersonMailingPostalCode,
            Account__r.PersonMailingCountry,
            
            Project__r.Name,
            Project__r.LeasingCompany__r.Name,
            
            Unit__r.UnitNumber__c,
            Unit__r.UnitType__c,
            Unit__r.Internal_Saleable_Area_Sq_F__c,
            Unit__r.External_Saleable_Area__c
            
            FROM LeasingOrder__c
            
            WHERE Id = :leasingOrderId
            
            LIMIT 1
        ];
    }
    
    /**
* Loads Primary Contact for the Leasing Account
*/
    /**
* Loads Primary Contact for the Leasing Account
*/
    private void loadPrimaryContact() {
        
        primaryContact = null;
        
        List<Contact> contacts = [
            SELECT
            Id,
            Name,
            Phone,
            Email,
            MobilePhone__c,
            Designation__c,
            PrimaryContact__c
            FROM Contact
            WHERE AccountId = :leasingOrder.Account__c
            AND PrimaryContact__c = true
            LIMIT 1
        ];
        
        if (!contacts.isEmpty()) {
            primaryContact = contacts[0];
        }
    }
    
    /**
* Loads Fitout Deposit Amount
*/
    private void loadFitoutDeposit() {
        
        fitoutDeposit = 0;
        
        List<LeasingOrdersOtherCharges__c> charges = [
            SELECT ChargeAmount__c 
            FROM LeasingOrdersOtherCharges__c
            WHERE LeasingOrder__c = :leasingOrder.Id
            AND Type__c = 'Fitout Deposit'
            LIMIT 1
        ];
        
        if (!charges.isEmpty() && charges[0].ChargeAmount__c  != null) {
            fitoutDeposit = charges[0].ChargeAmount__c ;
        }
    }
    
    /**
* Returns Customer Address
*/
    public String getAddress() {
        
        if (leasingOrder.Account__r.IsPersonAccount) {
            
            return joinAddress(
                leasingOrder.Account__r.PersonMailingStreet,
                leasingOrder.Account__r.PersonMailingCity,
                leasingOrder.Account__r.PersonMailingState,
                leasingOrder.Account__r.PersonMailingPostalCode,
                leasingOrder.Account__r.PersonMailingCountry
            );
        }
        
        return joinAddress(
            leasingOrder.Account__r.BillingStreet,
            leasingOrder.Account__r.BillingCity,
            leasingOrder.Account__r.BillingState,
            leasingOrder.Account__r.BillingPostalCode,
            leasingOrder.Account__r.BillingCountry
        );
    }
    
    /**
* Joins Address Fields
*/
    private String joinAddress(
        String street,
        String city,
        String state,
        String postalCode,
        String country
    ) {
        
        List<String> address = new List<String>();
        
        if (String.isNotBlank(street))
            address.add(street);
        
        if (String.isNotBlank(city))
            address.add(city);
        
        if (String.isNotBlank(state))
            address.add(state);
        
        if (String.isNotBlank(postalCode))
            address.add(postalCode);
        
        if (String.isNotBlank(country))
            address.add(country);
        
        return String.join(address, ', ');
    }
    
    /**
* Returns Lease Term in Years and Months
* Example:
* 5 Years
* 5 Years 2 Months
* 8 Months
*/
    public static String calculateLeaseTerm(Date startDate, Date endDate) {
        
        if (startDate == null || endDate == null) {
            return '';
        }
        
        Date adjustedEnd = endDate.addDays(1);
        
        Integer totalMonths = startDate.monthsBetween(adjustedEnd);
        
        Date monthEndDate = startDate.addMonths(totalMonths);
        
        if (monthEndDate > adjustedEnd) {
            totalMonths--;
        }
        
        Integer years = totalMonths / 12;
        Integer months = Math.mod(totalMonths, 12);
        
        List<String> parts = new List<String>();
        
        if (years > 0) {
            parts.add(
                years +
                (years == 1 ? ' Year' : ' Years')
            );
        }
        
        if (months > 0) {
            parts.add(
                months +
                (months == 1 ? ' Month' : ' Months')
            );
        }
        
        if (parts.isEmpty()) {
            parts.add('0 Month');
        }
        
        return String.join(parts, ' ');
    }
    
    /**
* Check mark / Cross for Lease Agreement
*/
    public String getLeaseAgreementSymbol() {
        
        return isPreliminary ? '✔' : '✘';
    }
    
    /**
* Check mark / Cross for Pending Signature
*/
    public String getPendingSignatureSymbol() {
        
        return isPreliminary ? '✘' : '✔';
    }
    
    /**
* Hardcoded for now.
* Replace later with actual field.
*/
    public String getUnitCondition() {
        
        return 'Shell and Core';
    }
    
    /**
* Static value as per requirement
*/
    public Decimal getLateOpeningFee() {
        
        return 5000;
    }
    
    /**
* Level is blank as per requirement
*/
    public String getLevel() {
        
        return '';
    }
}