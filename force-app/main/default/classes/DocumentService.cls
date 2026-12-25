/*
****************************************************************************************
Apex Class Name     : DocumentService
Created Date		: 15 Oct 2024
Description 		: This class is the service class for Document Object related logic
Modification Log    :
version			Date                 Author					Details
V1.0            15-10-2024           Biswajeet Samal		Initial Version
V1.1            17-11-2026           Mayank Joshi			Optimized the class and created generic methods for fetching the records using SOQL
****************************************************************************************
*/
public inherited sharing class DocumentService {
    private static DocumentService instance;
    
    private DocumentService() {
    }
    
    public static DocumentService getInstance() {
        if(instance == null) {
            instance = new DocumentService();
        }
        return instance;
    }
    
    private static final Map<Schema.SObjectType, Schema.SObjectField> DOCUMENT_PARENT_FIELD_MAP = new Map<Schema.SObjectType, Schema.SObjectField> {
        Account.SObjectType                         => Document__c.Account__c,
        Case.SObjectType                            => Document__c.Case__c,
        Contact.SObjectType                         => Document__c.Contact__c,
        Opportunity.SObjectType                     => Document__c.Opportunity__c,
        Handover__c.SObjectType                     => Document__c.Handover__c,
        Project__c.SObjectType                      => Document__c.Project__c,
        SalesOrder__c.SObjectType                   => Document__c.SalesOrder__c,
        Unit__c.SObjectType                         => Document__c.Unit__c,
        BrokerCommission__c.SObjectType             => Document__c.BrokerCommission__c,
        BrokerApplication__c.SObjectType            => Document__c.BrokerApplication__c,
        BrokerApplicant__c.SObjectType              => Document__c.BrokerApplicant__c,
        LeasingOrder__c.SObjectType                 => Document__c.LeasingOrder__c,
        LeasingReceiptAcknowledgment__c.SObjectType => Document__c.LeasingReceiptAcknowledgment__c,
        PaymentPlanSchedule__c.SObjectType          => Document__c.PaymentPlanSchedule__c,
        LeasingOrdersOtherCharges__c.SObjectType    => Document__c.LeasingOrdersOtherCharges__c,
        Lead.SObjectType                            => Document__c.Lead__c,
        AppRegistration__c.SObjectType              => Document__c.AppRegistration__c,
        HandoverPhase__c.SObjectType                => Document__c.HandoverPhase__c
    };
    
    public static final Set<String> requiredDocNames = new Set<String>{'MOU','Buyer Passport','CIF','Undertaking Letter','Resale Cancellation','POA Document','Buyer Emirates ID','Unit Registration','Title Deed','Passport'};
    
    public Document__c updateDocument(Document__c objDocument) {
        if(objDocument != NULL) {
            objDocument = updateDocuments(new List<Document__c>{objDocument})[0];
        }
        return objDocument;
    }
    
    public List<Document__c> updateDocuments(List<Document__c> documentList) {
        if(documentList != NULL && !documentList.isEmpty()) {
            update documentList;
        }
        return documentList;
    }
    
    public Document__c insertDocument(Document__c objDocument) {
        if(objDocument != NULL) {
            objDocument = insertDocuments(new List<Document__c>{objDocument})[0];
        }
        return objDocument;
    }
    
    public List<Document__c> insertDocuments(List<Document__c> documentList) {
        if(documentList != NULL && !documentList.isEmpty()) {
            insert documentList;
        }
        return documentList;
    }
    
    public List<Document__c> deleteDocuments(List<Document__c> documentList) {
        if (documentList != null && !documentList.isEmpty()) {
            delete documentList;
        }
        return documentList;
    }
    
    public List<Document__c> getDocumentByHandoverIdAndName(Id handoverId, String documentName) {
        return [SELECT Id, Name, Document_Name__c, DocumentType__c, ContentDocumentId__c, DocumentType__r.ShareWithCustomer__c, DocumentType__r.IsSystemUpload__c, DocumentType__r.MultiDocuments__c 
                FROM Document__c WHERE Document_Name__c = :documentName AND Handover__c = :handoverId  AND ContentDocumentId__c=null LIMIT 1];
    }
    
    public List<Document__c> getDocumentsByHandoverId(Id recordId) {
        return [SELECT Id, Document_Name__c, ContentDocumentId__c FROM Document__c WHERE (Document_Name__c = :HandoverConstants.HO_CHO_DeSnagging_Report OR Document_Name__c = :HandoverConstants.HO_SOA OR Document_Name__c = :HandoverConstants.HO_QA_DeSnagging_Report) AND Handover__c = :recordId];
    }
    
    public List<DocumentType__c> getDocTypes(String objectType, String recTypeDevName) {
        return [SELECT Id, Name, Type__c,Project__c,BrokerContactRole__c,TypeofEstablishment__c,IsDocgen__c,Active__c,DigitalSignature__c, ObjectType__c, Resale__c FROM DocumentType__c WHERE ObjectType__c = :objectType AND RecordTypeDevName__c=:recTypeDevName];
    }
    
    public Document__c getDocumentById(Id documentId) {
        return [SELECT Name, ContentDocumentId__c, DocumentType__r.Type__c, Content_Version_Id__c, Account__c, Project__c, BrokerCommission__c, BrokerCommission__r.SalesOrder__r.Opportunity__r.AccountId,
            			Case__c, Case__r.AccountId, Contact__c, Contact__r.AccountId, BrokerApplicant__c, BrokerApplicant__r.BrokerApplication__c, BrokerApplication__c
            	FROM Document__c WHERE Id = :documentId];
    }
    
    public List<Document__c> getDocumentsForHandover(List<String> documentsListToAttach, Handover__c handover) {
        return [SELECT Id, Document_Name__c, ContentDocumentId__c FROM Document__c WHERE Document_Name__c IN :documentsListToAttach AND (Handover__c = :handover.Id OR Project__c = :handover.Project__c)];
    }

    public List<Document__c> getDocumentsOnHandoversWithAttachments(Set<Id> handoverIds) {
        return [SELECT Id, Name, Document_Name__c, DocumentType__c, Handover__c, ContentDocumentId__c, Content_Version_Id__c FROM Document__c WHERE Handover__c IN :handoverIds AND ContentDocumentId__c != NULL];
    }
    
    public List<DocumentType__c> getDocTypes(String objectType) {
        return [SELECT Id, Name, Type__c, ObjectType__c,Project__c,BrokerContactRole__c,IsDocgen__c,Active__c,DigitalSignature__c, Customer_Type__c,RecordTypeDevName__c,TypeofEstablishment__c, Resale__c FROM DocumentType__c WHERE ObjectType__c = :objectType];
    }
    
    public List<DocumentType__c> getActiveDocTypesForRecordType(String objectType,String recTypeDevName) {
        return [SELECT Id, Name, Type__c,Project__c,IsDocgen__c,Active__c,DigitalSignature__c,Customer_Type__c FROM DocumentType__c WHERE ObjectType__c = :objectType AND RecordTypeDevName__c=:recTypeDevName AND Active__c = true];
    }
    
    public List<Document__c> getExistingDocuments(Set<Id> parentIds) {
        return [SELECT Id, DocumentType__c,DocumentType__r.Type__c, BrokerApplication__c, BrokerApplicant__c,Content_Version_Id__c, ContentDocumentId__c FROM Document__c WHERE BrokerApplication__c IN :parentIds OR BrokerApplicant__c IN :parentIds OR Case__c IN :parentIds];
    }
    
    public List<Document__c> getDocumentsByIds(Set<Id> documentIds) {
        return [SELECT Id, BrokerApplication__c,BrokerApplicant__c,Case__c FROM Document__c WHERE Id IN :documentIds];
    }
    
    public List<Document__c> getAppDocumentsByParentId(Id recordId) {
        List<Document__c> documentList = new List<Document__c>();
        if(recordId.getSObjectType() == Account.SobjectType) {
            documentList = [SELECT Id, Name, Document_Name__c, DocumentType__c, ContentDocumentId__c,
                CreatedDate, CreatedById, CreatedBy.Name,
                DocumentType__r.ShareWithCustomer__c, DocumentType__r.IsSystemUpload__c,
                DocumentType__r.MultiDocuments__c, DocumentType__r.Type__c
                FROM Document__c WHERE Account__c = :recordId AND DocumentType__r.IsAvailableForApp__c = true];
        }else if(recordId.getSObjectType() == Contact.SobjectType) {
            documentList = [SELECT Id, Name, Document_Name__c, DocumentType__c, ContentDocumentId__c,
                CreatedDate, CreatedById, CreatedBy.Name,
                DocumentType__r.ShareWithCustomer__c, DocumentType__r.IsSystemUpload__c,
                DocumentType__r.MultiDocuments__c, DocumentType__r.Type__c
                FROM Document__c WHERE Project__c = :recordId AND DocumentType__r.IsAvailableForApp__c = true];
        }
        return documentList;
    }
    
    public List<Document__c> getDocumentsWithContentDocIds(Set<Id> documentIds) {
        return [SELECT Id, ContentDocumentId__c FROM Document__c WHERE Id IN :documentIds AND ContentDocumentId__c != null];
    }
    
    public List<DocumentType__c> getActiveDocumentTypesByTypeAndObjectType(String objectType,List<String> typeNames) {
        return [SELECT Id, Name, Type__c, ObjectType__c, Project__c, BrokerContactRole__c, IsDocgen__c, Active__c, DigitalSignature__c, TypeofEstablishment__c, Resale__c FROM DocumentType__c WHERE ObjectType__c = :objectType AND Type__c IN :typeNames AND Active__c = true];
    }
    
    public List<Document__c> getCaseDocumentsWithFiles(Id caseId) {
        return [SELECT Id, Document_Name__c, ContentDocumentId__c FROM Document__c WHERE Case__c = :caseId AND ContentDocumentId__c != null AND Document_Name__c IN :requiredDocNames];
    }
    
    public List<DocumentType__c> getSuqurAlWatanDocumentTypes(Id accountI) {
        return [SELECT Id, Name, Type__c FROM DocumentType__c WHERE Type__c = 'Suqur Al Watan Employee Document' AND Active__c = true];
    }
    
    public Map<Id, Map<String, Document__c>> getSalesOrderDocumentsByTypes(Set<Id> salesOrderIds,List<String> documentTypes) {
        Map<Id, Map<String, Document__c>> result = new Map<Id, Map<String, Document__c>>();
        for(Document__c doc : [SELECT Id,SalesOrder__c,ContentDocumentId__c,Content_Version_Id__c,FileName__c,DocumentType__r.Type__c
            FROM Document__c WHERE SalesOrder__c IN :salesOrderIds AND DocumentType__r.Type__c IN :documentTypes AND ContentDocumentId__c != null]) {
            if(!result.containsKey(doc.SalesOrder__c)) {
                result.put(doc.SalesOrder__c,new Map<String, Document__c>());
            }
            result.get(doc.SalesOrder__c).put(doc.DocumentType__r.Type__c, doc);
        }
        return result;
    }
    
    public List<Document__c> getCommunityDocuments(Id communityId, String docType) {
        return [SELECT Content_Version_Id__c, ContentDocumentId__c, DocumentType__r.Type__c FROM Document__c WHERE Community__c =: communityId AND DocumentType__r.Type__c =: docType AND (Content_Version_Id__c != null OR ContentDocumentId__c != null) ORDER BY CreatedDate DESC LIMIT 1];
    }
    
    public List<Document__c> getDocumentsByNameAndParentIds(List<String> documentNameList, Set<Id> parentRecordIds, Schema.SObjectType parentSobject) {
        Schema.SObjectField parentLookup = DOCUMENT_PARENT_FIELD_MAP.get(parentSobject);
        if (parentLookup == null) {
            return new List<Document__c>();
        }
        String parentField = parentLookup.getDescribe().getName();
        String query = 'SELECT Id, Name, Document_Name__c, ContentDocumentId__c,DocumentType__r.Type__c, Content_Version_Id__c, ' + parentField
            		+ ' FROM Document__c WHERE Document_Name__c IN :documentNameList AND ' + parentField + ' IN :parentRecordIds';
        return Database.query(query);
    }
    
    public List<Document__c> getDocumentsByParentIds(Set<Id> parentRecordIds, Schema.SObjectType parentSobject) {
        Schema.SObjectField parentLookup = DOCUMENT_PARENT_FIELD_MAP.get(parentSobject);
        if (parentLookup == null || parentRecordIds == null || parentRecordIds.isEmpty()) {
            return new List<Document__c>();
        }
        String parentField = parentLookup.getDescribe().getName();
        String query = 'SELECT Id, Name, Document_Name__c, DocumentType__c, DocumentType__r.Type__c, ContentDocumentId__c, Content_Version_Id__c, '
                    + 'CreatedDate, CreatedById, CreatedBy.Name, '
                    + 'DocumentType__r.ShareWithCustomer__c, DocumentType__r.IsSystemUpload__c, DocumentType__r.MultiDocuments__c, '
                    + 'FileName__c, FileSizeMB__c, FileType__c, Account__c, Case__c, Contact__c, Opportunity__c, Handover__c, Project__c, '
                    + 'DocumentType__r.ObjectType__c, BrokerApplication__r.Id, BrokerApplication__r.Name, BrokerApplicant__r.Id, BrokerApplicant__r.BrokerContactRole__c, '
                    + 'BrokerApplicant__r.Title__c, BrokerApplicant__r.FirstName__c, BrokerApplicant__r.MiddleName__c, BrokerApplicant__r.LastName__c, '
                    + 'SalesOrder__c, Unit__c, BrokerCommission__c, BrokerApplication__c, BrokerApplicant__c, LeasingOrder__c, '
                    + 'LeasingReceiptAcknowledgment__c, PaymentPlanSchedule__c, LeasingOrdersOtherCharges__c, Lead__c '
                    + 'FROM Document__c';
        query += ' WHERE ' + parentField + ' IN :parentRecordIds';
        return Database.query(query);
    }
    
    public List<Document__c> getDocumentsByNameAndParentIdsWithAttachments(List<String> documentNameList, Set<Id> parentRecordIds, Schema.SObjectType parentSobject) {
        Schema.SObjectField parentLookup = DOCUMENT_PARENT_FIELD_MAP.get(parentSobject);
        if (parentLookup == null) {
            return new List<Document__c>();
        }
        String parentField = parentLookup.getDescribe().getName();
        String query = 'SELECT Id, Name, Document_Name__c, ContentDocumentId__c, DocumentType__r.Type__c, Content_Version_Id__c, ' + parentField
            		+ ' FROM Document__c WHERE Content_Version_Id__c != null';
        query += ' AND Document_Name__c IN :' + 'documentNameList' + ' AND ' + parentField + ' IN :' + 'parentRecordIds';
        return Database.query(query);
    }
    
    public List<Document__c> getNamedDocumentsByParentIds(Set<Id> parentRecordIds, Schema.SObjectType parentSobject) {
        Schema.SObjectField parentLookup = DOCUMENT_PARENT_FIELD_MAP.get(parentSobject);
        if (parentLookup == null) {
            return new List<Document__c>();
        }
        String parentField = parentLookup.getDescribe().getName();
        String query = 'SELECT Id, Name, Document_Name__c, ' + parentField + ' FROM Document__c WHERE ' + parentField + ' IN :parentRecordIds AND Document_Name__c != null';
        return Database.query(query);
    }
    
    public List<Document__c> getDocumentsByParentIdsAndDocumentType(Set<Id> parentRecordIds, List<String> documentTypeList, Schema.SObjectType parentSobject) {
        Schema.SObjectField parentLookup = DOCUMENT_PARENT_FIELD_MAP.get(parentSobject);
        if (parentLookup == null) {
            return new List<Document__c>();
        }
        String parentField = parentLookup.getDescribe().getName();
        String query = 'SELECT Id, Name, Document_Name__c, DocumentType__c, DocumentType__r.Type__c, ContentDocumentId__c, Content_Version_Id__c, '
                    + 'CreatedDate, CreatedById, CreatedBy.Name, DocumentType__r.ShareWithCustomer__c, DocumentType__r.IsSystemUpload__c, DocumentType__r.MultiDocuments__c, ' + parentField
                    + ' FROM Document__c WHERE DocumentType__r.Type__c IN :documentTypeList AND ' + parentField + ' IN :parentRecordIds';
        return Database.query(query);
    }
    
    public void addFile(String base64, String filename, Id documentId) {
        try {
            DocumentService objDocumentService = DocumentService.getInstance();
            ContentService objContentService = ContentService.getInstance();
            Document__c objDocument = objDocumentService.getDocumentById(documentId);
            if(String.isNotBlank(objDocument.ContentDocumentId__c)) {
                objContentService.deleteContentDocument(new ContentDocument(Id = objDocument.ContentDocumentId__c));
            }
            ContentVersion cv = objContentService.insertContentVersion(base64, fileName);
            Id contentDocumentId = objContentService.getContentDocumentId(cv.Id);
            ContentDocumentLink cdl = objContentService.insertContentDocumentLink(contentDocumentId, documentId);
            objDocument.ContentDocumentId__c = contentDocumentId;
            objDocumentService.updateDocument(objDocument);
        } catch(System.exception ex) {
            throw new AuraHandledException('Error: '+ ex.getMessage());
        }
    }
    
    public List<String> getDocWithProfileAccess(String profileName) {
        List<String> docList = new List<String>();
        if(String.isNotBlank(profileName)) {
            List<Document_Set_Up_Config__mdt> documentList = MetadataService.getInstance().getDocumentSetupConfigsByProfileAccess(HandoverConstants.HANDOVER_SOBJECT, profileName);
            if(documentList != null && !documentList.isEmpty()) {
                for(Document_Set_Up_Config__mdt doc : documentList) {
                    docList.add(doc.MasterLabel);
                }
                return docList;
            }
        }
        return null;
    }
    
    public List<Document__c> getDocumentsByApplicationNumber(String applicationNumber) {
        List<Document__c> allDocuments = new List<Document__c>();
        
        BrokerApplication__c app = BrokerApplicationService.getInstance().getBrokerApplicationByNumber(applicationNumber);     
        if (app != null) {
            allDocuments.addAll(getDocumentsByParentIds(new Set<Id>{ app.Id }, BrokerApplication__c.SObjectType));
            
            List<BrokerApplicant__c> applicants = BrokerApplicantService.getInstance().getExistingApplicantsByApplicationId(app.Id);      
            if (!applicants.isEmpty()) {
                allDocuments.addAll(getDocumentsByParentIds(new Map<Id, BrokerApplicant__c>(applicants).keySet(), BrokerApplicant__c.SObjectType));
            }
        }
        return allDocuments;
    }
    
}