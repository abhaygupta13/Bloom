@isTest
public class BankAccDetailInquirySRHandlerTest{

    @TestSetup
    static void makeData(){
        Id AccountRecordTypeId = [Select id,Name from RecordType where Name='Organization Account'].id;
        Account tempAcc=new Account(
            RecordTypeId=AccountRecordTypeId,
            Name= 'test'
            
        );
        insert tempAcc;
        Contact tempContact =new Contact(
            LastName='test',
            AccountId=tempAcc.id,
            Email='test@gmail.com'
        );
        insert tempContact;

        Project__c testProject=new Project__c(
                Name='Test Project'
        );
        insert testProject;
        
        BuildingSection__c testBuilding=new BuildingSection__c(
            Name='Test Building',
            BuildingSectionCode__c='BL-CAS',
            Project__c=testProject.Id
            
        );
        insert testBuilding;
        
        Unit__c testUnit=new Unit__c(
            Name='test Unit',
            Status__c='Booked',
            UnitType__c='Townhouse',
            BuildingSectionName__c=testBuilding.id,
            Project__c=testProject.Id,
            PropertyUsage__c='Residential',
            UnitView__c  ='Beach Side',
            FloorNumber__c='01',
            NumberOfBedrooms__c='3',
            UnitModel__c='1BHK',
            SellingPrice__c= 700000
            
        );
        insert testUnit;

        SalesOrder__c testOrder = new SalesOrder__c(
            Name = 'Test Order',
            Status__c = 'Booked',
            Contact__c=tempContact.id,
            Unit__c =testUnit.id,
            Account__c = tempAcc.Id
            //Opportunity__c=tempOpp.Id            
        );
        insert testOrder;

        // Create test ServiceCatalog record
        ServiceCatalog__c testServiceCatalog = new ServiceCatalog__c(
            Name = 'Test Service Catalog',
            Type__c = 'Service Request',
            Category__c = 'Financial - Payment Service',
            SubCategory__c = 'Bank Account Details Inquiry',
            RecordTypeDevName__c = 'BankAccountDetailsInquiry',
            AvailableForOwner__c = true
        );
        insert testServiceCatalog;
        system.debug('testServiceCatalog----->'+testServiceCatalog);
        
        List<ServiceAction__c> stepList = new list<ServiceAction__c>();
        // Create test ServiceAction record
        // ServiceAction__c testServiceAction1 = new ServiceAction__c(
        //     ServiceCatalog__c = testServiceCatalog.Id,
        //     TaskType__c = 'Default Unit',
        //     TaskSubType__c = 'CRM Team Task',
        //     TaskSubject__c = 'Contact Center Team Task',
        //     Due_in_days__c = 2,
        //     Order__c = 1
        // ); 
        // stepList.add(testServiceAction1);
        ServiceAction__c testServiceAction2 = new ServiceAction__c(
            ServiceCatalog__c = testServiceCatalog.Id,
            TaskType__c = 'Default Unit',
            TaskSubType__c = 'CRM Team Task',
            TaskSubject__c = 'CRM Team Task',
            Due_in_days__c = 2,
            Order__c = 1
        );
        stepList.add(testServiceAction2);
              
        ServiceAction__c testServiceAction3 = new ServiceAction__c(
            ServiceCatalog__c = testServiceCatalog.Id,
            TaskType__c = 'Default Unit',
            TaskSubType__c = 'Finance Team Task',
            TaskSubject__c = 'Finance Team Task',
            //Due_in_days__c = 2,
            Order__c = 2,
            FinalTask__c = true
        );
        stepList.add(testServiceAction3);
        ServiceAction__c testServiceAction4 = new ServiceAction__c(
            ServiceCatalog__c = testServiceCatalog.Id,
            TaskType__c = 'Default Unit',
            TaskSubType__c = 'CRM Team Task',
            TaskSubject__c = 'CRM Team Task',
            //Due_in_days__c = 2,
            Order__c = 3
        );
        stepList.add(testServiceAction4);

        insert stepList;

        List<DocumentType__c> docList = new List<DocumentType__c>();
        DocumentType__c doc1 = new DocumentType__c(ObjectType__c = 'Case',
                                        RecordTypeDevName__c = 'BankAccountDetailsInquiry',
                                        Type__c = 'SOA',
                                        Active__c = true);
        docList.add(doc1);
        DocumentType__c doc2 = new DocumentType__c(ObjectType__c = 'Case',
                                        RecordTypeDevName__c = 'BankAccountDetailsInquiry',
                                        Type__c = 'Payment Receipt',
                                        Active__c = true);
        docList.add(doc2);
        DocumentType__c doc3 = new DocumentType__c(ObjectType__c = 'Case',
                                        RecordTypeDevName__c = 'BankAccountDetailsInquiry',
                                        Type__c = 'Third Party EID',
                                        Active__c = true);
        docList.add(doc3);
        DocumentType__c doc4 = new DocumentType__c(ObjectType__c = 'Case',
                                        RecordTypeDevName__c = 'BankAccountDetailsInquiry',
                                        Type__c = 'Third Party Form',
                                        Active__c = true);
        docList.add(doc4);
        DocumentType__c doc5 = new DocumentType__c(ObjectType__c = 'Case',
                                        RecordTypeDevName__c = 'BankAccountDetailsInquiry',
                                        Type__c = 'Proof of Payment',
                                        Active__c = true);
        docList.add(doc5);
        insert docList;
    }
    
     @isTest
    static void validatyTest(){
        SalesOrder__c so = [Select Id, Account__c, Unit__c from Salesorder__c limit 1];
        ServiceRequestController.validateEligibility(so.id,'Bank Account Details Inquiry',so.Account__c,so.Unit__c,false);
    }
    
    @isTest
    static void createCaseTest(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
    }
    
    @isTest
    static void validateCaseTest(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
        BankAccDetailInquirySRHandler i = BankAccDetailInquirySRHandler.getInstance();
        i.validateCaseForNextReview(null);
    }
    
     @isTest
    static void validateCaseTest1(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c, Payment_Booked__c, Finance_Document_Verified__c, 
                   FinanceDocumentsUploadedManually__c, ServiceCatalog__c, Status,
                   CaseType__c, SubType__c, RecordTypeId, AccountId, StopEmailsToCustomer__c,
                   Sales_Order__c, TPFType__c, DocumentsVerifiedUploaded__c, POPUploaded__c
                   from case where id =: caseData.get('caseId')];
        cs.step__c = '1';
        cs.Payment_Booked__c = 'Yes';
        update cs;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
        BankAccDetailInquirySRHandler i = BankAccDetailInquirySRHandler.getInstance();
        i.validateCaseForNextReview(cs);
        i.finaliValidation(cs);
        cs.Step__c = '3';
        cs.TPFType__c = 'Individual';
        cs.Finance_Document_Verified__c = 'Yes';
        update cs;
        i.validateCaseForNextReview(cs);
        i.finaliValidation(cs);
        //cs.FinanceDocumentsUploadedManually__c = 'Yes';
        cs.Step__c = 'Final';
        cs.POPUploaded__c = 'Yes';
        cs.FinanceDocumentsUploadedManually__c = 'Yes';
        update cs;
        i.validateCaseForNextReview(cs);
        i.finaliValidation(cs);
    }
    
    @isTest
    static void validateCaseTest2(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c, Payment_Booked__c, Finance_Document_Verified__c, 
                   FinanceDocumentsUploadedManually__c, ServiceCatalog__c, Status,
                   CaseType__c, SubType__c, RecordTypeId, AccountId, StopEmailsToCustomer__c,
                   Sales_Order__c, TPFType__c, DocumentsVerifiedUploaded__c, POPUploaded__c
                   from case where id =: caseData.get('caseId')];
        cs.step__c = '1';
        cs.POPUploaded__c = 'Yes';
        update cs;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
        BankAccDetailInquirySRHandler i = BankAccDetailInquirySRHandler.getInstance();
        i.forceCloseCurrentTaks(cs);
        i.sendClarificationEmail(cs, new List<String>{'test description'}, 'Service Request');
    }
    
    @isTest
    static void validateCaseTest3(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = '1';
        cs.POPUploaded__c = 'Yes';
        update cs;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('This is a test PDF content'), 
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        Id cdId = cv.ContentDocumentId;
        list<Document__c> docList = new List<Document__c>();
        DocumentService docService = DocumentService.getInstance();
        for(Document__c doc : docService.getDocumentsByNameAndParentIds(new List<String>{'Proof of Payment'}, new Set<Id>{ cs.Id }, Case.SObjectType)){
            doc.ContentDocumentId__c = cdId;
            docList.add(doc);
        }
        update docList;
        
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest4(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = '1';
        cs.POPUploaded__c = 'No';
        update cs;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest5(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = '2';
        cs.POPUploaded__c = 'Yes';
        update cs;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest6(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = '2';
        cs.POPUploaded__c = 'Yes';
        update cs;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('This is a test PDF content'), 
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        Id cdId = cv.ContentDocumentId;
        list<Document__c> docList = new List<Document__c>();
        DocumentService docService = DocumentService.getInstance();
        for(Document__c doc : docService.getDocumentsByNameAndParentIds(new List<String>{'Proof of Payment'}, new Set<Id>{ cs.Id }, Case.SObjectType)){
            doc.ContentDocumentId__c = cdId;
            docList.add(doc);
        }
        update docList;
        
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest7(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = '2';
        cs.POPUploaded__c = 'No';
        update cs;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest8(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = '3';
        update cs;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest9(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = '3';
        update cs;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('This is a test PDF content'), 
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        Id cdId = cv.ContentDocumentId;
        list<Document__c> docList = new List<Document__c>();
        DocumentService docService = DocumentService.getInstance();
        for(Document__c doc : docService.getDocumentsByNameAndParentIds(new List<String>{'Third Party Form','Third Party EID'}, new Set<Id>{ cs.Id }, Case.SObjectType)){
            doc.ContentDocumentId__c = cdId;
            docList.add(doc);
        }
        update docList;
        
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    
    @isTest
    static void validateCaseTest10(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = 'Final';
        cs.POPUploaded__c = 'Yes';
        update cs;
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('This is a test PDF content'), 
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        Id cdId = cv.ContentDocumentId;
        list<Document__c> docList = new List<Document__c>();
        DocumentService docService = DocumentService.getInstance();
        for(Document__c doc : docService.getDocumentsByNameAndParentIds(new List<String>{'Proof of Payment'}, new Set<Id>{ cs.Id }, Case.SObjectType)){
            doc.ContentDocumentId__c = cdId;
            docList.add(doc);
        }
        update docList;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest11(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = 'Final';
        cs.IsThirdPartyNeeded__c = 'No';
        cs.POPUploaded__c = 'Yes';
        update cs;
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('This is a test PDF content'), 
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        Id cdId = cv.ContentDocumentId;
        list<Document__c> docList = new List<Document__c>();
        DocumentService docService = DocumentService.getInstance();
        for(Document__c doc : docService.getDocumentsByNameAndParentIds(new List<String>{'Proof of Payment'}, new Set<Id>{ cs.Id }, Case.SObjectType)){
            doc.ContentDocumentId__c = cdId;
            docList.add(doc);
        }
        update docList;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest12(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = 'Final';
        cs.IsThirdPartyNeeded__c = 'No';
        cs.Payment_Booked__c = 'Yes';
        cs.Finance_document_verified__c = 'Yes';
        cs.POPUploaded__c = 'Yes';
        update cs;
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('This is a test PDF content'), 
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        Id cdId = cv.ContentDocumentId;
        list<Document__c> docList = new List<Document__c>();
        DocumentService docService = DocumentService.getInstance();
        for(Document__c doc : docService.getDocumentsByNameAndParentIds(new List<String>{'Proof of Payment'}, new Set<Id>{ cs.Id }, Case.SObjectType)){
            doc.ContentDocumentId__c = cdId;
            docList.add(doc);
        }
        update docList;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
    
    @isTest
    static void validateCaseTest13(){
        SalesOrder__c so = [Select id,Account__c,Unit__c from Salesorder__c limit 1];
        test.StartTest();
        Map<String,String> caseData = ServiceRequestController.createCaseRecord(so.id,'Service Request','Financial - Payment Service','Bank Account Details Inquiry',so.Account__c,so.Unit__c,'test','Email',false);
        Case cs = [Select id, Step__c from case where id =: caseData.get('caseId')];
        cs.step__c = 'Final';
        cs.IsThirdPartyNeeded__c = 'Yes';
        cs.POPUploaded__c = 'Yes';
        update cs;
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('This is a test PDF content'), 
            IsMajorVersion = true
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        Id cdId = cv.ContentDocumentId;
        list<Document__c> docList = new List<Document__c>();
        DocumentService docService = DocumentService.getInstance();
        for(Document__c doc : docService.getDocumentsByNameAndParentIds(new List<String>{'Proof of Payment'}, new Set<Id>{ cs.Id }, Case.SObjectType)){
            doc.ContentDocumentId__c = cdId;
            docList.add(doc);
        }
        update docList;
        test.stopTest();
        ReviewStepValidatorController.validateForNextReview(caseData.get('caseId'));
    }
}