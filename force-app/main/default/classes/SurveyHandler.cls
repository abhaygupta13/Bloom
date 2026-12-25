public inherited sharing class SurveyHandler {
    private static final string SALES_CUSTOMER_SURVEY_TYPE { get { return 'Sales Customer Survey'; } }
    private static final string SALES_BROKER_SURVEY_TYPE { get { return 'Sales Broker Survey'; } }
    private static final string HANDOVER_SURVEY_TYPE { get { return 'Handover Survey'; } }
    private static final string BFM_SURVEY_TYPE { get { return 'BFM Customer Survey'; } }
    private static final string NEW_LEASING_SURVEY_TYPE { get { return 'New Leasing Survey'; } }
    private static final string RENEWAL_LEASING_SURVEY_TYPE { get { return 'Renewal Survey'; } }

    public static void sendSalesCustomerSurvey(Set<Id> soldSalesOrderIds){
        SalesOrderService orderServiceObj = SalesOrderService.getInstance();
        List<SalesOrder__c> salesOrderList = orderServiceObj.getNewSalesOrdersByIds(soldSalesOrderIds);

        List<Survey__c> svListToInsert = new List<Survey__c>();
        for(SalesOrder__c soRec : salesOrderList){
            Survey__c svRec1 = new Survey__c();
            svRec1.SalesOrder__c = soRec.Id;
            svRec1.Account__c = soRec.Account__c;
            svRec1.BookingDate__c = soRec.BookingDate__c;
            svRec1.Email__c = soRec.Account__r.PersonEmail;
            svRec1.FirstName__c = soRec.Account__r.FirstName;
            svRec1.LastName__c = soRec.Account__r.LastName;
            svRec1.Project__c = soRec.Unit__r != null ? soRec.Unit__r.Project__c : null;
            svRec1.ProjectName__c = soRec.ProjectName__c;
            svRec1.SalesManager__c = soRec.SalesManager__c;
            svRec1.SalesType__c = soRec.Direct_Indirect__c;
            svRec1.SurveyType__c = SALES_CUSTOMER_SURVEY_TYPE;
            svRec1.Unit__c = soRec.Unit__c;
            svRec1.UnitNumber__c = soRec.Unit__r.UnitNumber__c;
            svListToInsert.add(svRec1);
            if(soRec.Sale_Type__c == 'Resale' && soRec.Resale__c && soRec.ResaleBrokerAgency__c != NULL && soRec.ResaleBrokerAgent__c != NULL
                    && soRec.ResaleBrokerAgent__r.Email != NULL){
                Survey__c svRec2 = new Survey__c();
                svRec2.SalesOrder__c = soRec.Id;
                svRec2.Account__c = soRec.ResaleBrokerAgency__c;
                svRec2.BookingDate__c = soRec.BookingDate__c;
                svRec2.Email__c = soRec.ResaleBrokerAgent__r.Email;
                svRec2.AgencyName__c = soRec.ResaleBrokerAgency__r.Name;
                svRec2.Project__c = soRec.Unit__r != null ? soRec.Unit__r.Project__c : null;
                svRec2.ProjectName__c = soRec.ProjectName__c;
                svRec2.SalesManager__c = soRec.SalesManager__c;
                svRec2.SalesType__c = soRec.Direct_Indirect__c;
                svRec2.SurveyType__c = SALES_BROKER_SURVEY_TYPE;
                svRec2.Unit__c = soRec.Unit__c;
                svRec2.UnitNumber__c = soRec.Unit__r.UnitNumber__c;
                svListToInsert.add(svRec2);
            }
            else if(soRec.Opportunity__c != NULL && soRec.Opportunity__r.BrokerAgencyAccount__c != NULL && soRec.Opportunity__r.BrokerAgentContact__c != NULL
                    && soRec.Opportunity__r.BrokerAgentContact__r.Email != NULL){
                Survey__c svRec2 = new Survey__c();
                svRec2.SalesOrder__c = soRec.Id;
                svRec2.Account__c = soRec.Opportunity__r.BrokerAgencyAccount__c;
                svRec2.BookingDate__c = soRec.BookingDate__c;
                svRec2.Email__c = soRec.Opportunity__r.BrokerAgentContact__r.Email;
                svRec2.AgencyName__c = soRec.Opportunity__r.BrokerAgencyAccount__r.Name;
                svRec2.Project__c = soRec.Unit__r != null ? soRec.Unit__r.Project__c : null;
                svRec2.ProjectName__c = soRec.ProjectName__c;
                svRec2.SalesManager__c = soRec.SalesManager__c;
                svRec2.SalesType__c = soRec.Direct_Indirect__c;
                svRec2.SurveyType__c = SALES_BROKER_SURVEY_TYPE;
                svRec2.Unit__c = soRec.Unit__c;
                svRec2.UnitNumber__c = soRec.Unit__r.UnitNumber__c;
                svListToInsert.add(svRec2);
            }
        }
        SurveyService surveyServiceInstance = SurveyService.getInstance();
        surveyServiceInstance.insertSurveys(svListToInsert);
    }

    public static void sendBrokerSurvey(){
        
    }

    public static void sendHandoverSurvey(Set<Id> completedHandoverIdsSet){
        HandoverService handoverServiceObj = HandoverService.getInstance();
        List<Handover__c> handoverList = handoverServiceObj.getHandoverWithProjectAndUnit(completedHandoverIdsSet);

        List<Survey__c> svListToInsert = new List<Survey__c>();
        for(Handover__c hoRec : handoverList){
            Survey__c svRec1 = new Survey__c();
            svRec1.Handover__c = hoRec.Id;
            svRec1.Account__c = hoRec.Account__c;
            //svRec1.BookingDate__c = soRec.BookingDate__c;
            svRec1.Email__c = hoRec.Account__r.PersonEmail;
            svRec1.FirstName__c = hoRec.Account__r.FirstName;
            svRec1.LastName__c = hoRec.Account__r.LastName;
            svRec1.Project__c = hoRec.Project__c;
            svRec1.ProjectName__c = hoRec.Project_Name__c;
            svRec1.Handover_Name__c = hoRec.Name;
            svRec1.Handover_Date__c = hoRec.Date__c;
            //svRec1.SalesManager__c = soRec.SalesManager__c;
            //svRec1.SalesType__c = soRec.Direct_Indirect__c;
            svRec1.SurveyType__c = HANDOVER_SURVEY_TYPE;
            svRec1.Unit__c = hoRec.Unit__c;
            svRec1.UnitNumber__c = hoRec.Unit__r.UnitNumber__c;
            svListToInsert.add(svRec1);
        }
        SurveyService surveyServiceInstance = SurveyService.getInstance();
        surveyServiceInstance.insertSurveys(svListToInsert);
    }

    public static void sendBFMCaseSurvey(Set<Id> caseIds){
        if(caseIds == null || caseIds.isEmpty()){
            return;
        }
        CaseService objCaseService = CaseService.getInstance();
        SurveyService objSurveyService = SurveyService.getInstance();
        List<Case> caseList = objCaseService.getCaseByIds(new Set<Id>(caseIds));

        List<Survey__c> svListToInsert = new List<Survey__c>();

        for(Case caseObj : caseList){
            Survey__c svRec = new Survey__c();
            svRec.Case__c = caseObj.Id;
            svRec.Account__c = caseObj.AccountId;
            svRec.Email__c = caseObj.RequesterEmail__c;
            svRec.Unit__c = caseObj.Unit__c;
            svRec.SurveyType__c = BFM_SURVEY_TYPE;
            svRec.FirstName__c = caseObj.RequesterName__c;
            svRec.Project__c = caseObj.Unit__r.Project__c;
            svListToInsert.add(svRec);
        }

        if(!svListToInsert.isEmpty()){
            objSurveyService.insertSurveys(svListToInsert);
        }
    }

    public static void sendLeasingSurvey(Set<Id> leasingOrderIds){
        if(leasingOrderIds == null || leasingOrderIds.isEmpty()){
            return;
        }
        
        // Prevent duplicate surveys if a survey has already been created for the LeasingOrder
        Set<Id> existingSurveyLOIds = new Set<Id>();
        for (Survey__c existingSurvey : [
            SELECT LeasingOrder__c 
            FROM Survey__c 
            WHERE LeasingOrder__c IN :leasingOrderIds
        ]) {
            if (existingSurvey.LeasingOrder__c != null) {
                existingSurveyLOIds.add(existingSurvey.LeasingOrder__c);
            }
        }
        
        List<LeasingOrder__c> leasingOrders = [
            SELECT Id, Account__c, Account__r.IsPersonAccount, Account__r.PersonContactId,
                   Account__r.PersonEmail, Account__r.FirstName, Account__r.LastName,
                   Account__r.CompanyEmail__c, Account__r.Name,
                   LeaseType__c, Unit__c, Unit__r.UnitNumber__c, Project__c, Project__r.Name
            FROM LeasingOrder__c 
            WHERE Id IN :leasingOrderIds
        ];
        
        List<Survey__c> svListToInsert = new List<Survey__c>();
        
        for (LeasingOrder__c lo : leasingOrders) {
            if (existingSurveyLOIds.contains(lo.Id)) {
                continue; // Skip if already surveyed
            }
            Survey__c sv = new Survey__c();
            sv.LeasingOrder__c = lo.Id;
            sv.Account__c      = lo.Account__c;
            
            if (lo.Account__r != null && lo.Account__r.IsPersonAccount) {
                sv.Contact__c   = lo.Account__r.PersonContactId;
                sv.Email__c     = lo.Account__r.PersonEmail;
                sv.FirstName__c = lo.Account__r.FirstName;
                sv.LastName__c  = lo.Account__r.LastName;
            } else if (lo.Account__r != null) {
                sv.Contact__c   = null;
                sv.Email__c     = lo.Account__r.CompanyEmail__c;
                sv.FirstName__c = lo.Account__r.Name;
                sv.LastName__c  = '';
            }
            
            // Only create survey if email exists
            if (String.isBlank(sv.Email__c)) {
                continue;
            }
            
            sv.Project__c      = lo.Project__c;
            sv.ProjectName__c  = lo.Project__r != null ? lo.Project__r.Name : null;
            sv.Unit__c         = lo.Unit__c;
            sv.UnitNumber__c   = lo.Unit__r != null ? lo.Unit__r.UnitNumber__c : null;
            
            if (lo.LeaseType__c == 'Renewal') {
                sv.SurveyType__c = RENEWAL_LEASING_SURVEY_TYPE;
            } else {
                sv.SurveyType__c = NEW_LEASING_SURVEY_TYPE;
            }
            
            svListToInsert.add(sv);
        }
        
        if (!svListToInsert.isEmpty()) {
            SurveyService.getInstance().insertSurveys(svListToInsert);
        }
    }
}