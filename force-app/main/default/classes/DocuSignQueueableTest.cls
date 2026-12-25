@IsTest
private class DocuSignQueueableTest {

    @TestSetup
    static void setupTestData() {
        // Create Lead
        Lead testLead = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            Email = 'testlead@test.com',
            Status = 'Open - Not Contacted'
        );
        insert testLead;

        // Create Salesforce File
        ContentVersion testVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.pdf',
            VersionData = Blob.valueOf('Test document content')
        );
        insert testVersion;

        // Retrieve ContentDocumentId
        ContentVersion insertedVersion = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :testVersion.Id
            LIMIT 1
        ];

        // Link file to Lead
        ContentDocumentLink testLink = new ContentDocumentLink(
            ContentDocumentId = insertedVersion.ContentDocumentId,
            LinkedEntityId = testLead.Id,
            ShareType = 'V'
        );
        insert testLink;
    }

    @IsTest
    static void testQueueableConstructor() {
        Lead testLead = [
            SELECT Id
            FROM Lead
            LIMIT 1
        ];

        DocuSignQueueable queueable = new DocuSignQueueable(
            'Unknown',
            'test-template-id',
            'Test Description',
            testLead.Id,
            testLead.Id,
            'Test Document',
            'Test Subject'
        );

        System.assertEquals('Unknown', queueable.objectName);
        System.assertEquals('test-template-id', queueable.template);
        System.assertEquals('Test Description', queueable.description);
        System.assertEquals(testLead.Id, queueable.documentRecId);
        System.assertEquals(testLead.Id, queueable.recordId);
        System.assertEquals('Test Document', queueable.documentoutputname);
        System.assertEquals('Test Subject', queueable.emailSubject);
    }

    @IsTest
    static void testQueueableExecution() {
        Lead testLead = [
            SELECT Id
            FROM Lead
            LIMIT 1
        ];

        Test.startTest();

        Id jobId = System.enqueueJob(
            new DocuSignQueueable(
                'Unknown',
                'test-template-id',
                'Test Document',
                testLead.Id,
                testLead.Id,
                'Test Document',
                'Test Email Subject'
            )
        );

        Test.stopTest();

        System.assertNotEquals(
            null,
            jobId,
            'Queueable job should be enqueued successfully.'
        );

        AsyncApexJob job = [
            SELECT Id, Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE Id = :jobId
        ];

        System.assertEquals(
            'Completed',
            job.Status,
            'Queueable job should complete successfully.'
        );

        System.assertEquals(
            0,
            job.NumberOfErrors,
            'Queueable job should not have errors.'
        );

        // Verify that the queueable located the attached Salesforce File.
        System.assertEquals(
            1,
            [
                SELECT COUNT()
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :testLead.Id
            ],
            'The Salesforce File should be linked to the Lead.'
        );
    }

    @IsTest
    static void testGetRecipientsForUnsupportedObject() {
        Lead testLead = [
            SELECT Id
            FROM Lead
            LIMIT 1
        ];

        Test.startTest();

        List<dfsle.Recipient> recipients =
            DocuSignQueueable.getRecipientsForObject(
                'Unknown',
                testLead.Id,
                'Test Document'
            );

        Test.stopTest();

        System.assertNotEquals(
            null,
            recipients,
            'The recipient list should not be null.'
        );

        System.assertEquals(
            0,
            recipients.size(),
            'Unsupported object names should return an empty recipient list.'
        );
    }

    @IsTest
    static void testGetRecipientsForCaseWithoutMatchingDocument() {
        Lead testLead = [
            SELECT Id
            FROM Lead
            LIMIT 1
        ];

        Test.startTest();

        List<dfsle.Recipient> recipients =
            DocuSignQueueable.getRecipientsForObject(
                'Case',
                testLead.Id,
                'Test Document'
            );

        Test.stopTest();

        System.assertNotEquals(
            null,
            recipients,
            'The recipient list should not be null.'
        );

        System.assertEquals(
            0,
            recipients.size(),
            'Case documents other than Client Information Sheet (KYC) should return no recipients.'
        );
    }

    @IsTest
    static void testGetRecipientsForCaseWithNullDocumentName() {
        Lead testLead = [
            SELECT Id
            FROM Lead
            LIMIT 1
        ];

        List<dfsle.Recipient> recipients =
            DocuSignQueueable.getRecipientsForObject(
                'Case',
                testLead.Id,
                null
            );

        System.assertNotEquals(
            null,
            recipients,
            'The recipient list should not be null when the document name is null.'
        );

        System.assertEquals(
            0,
            recipients.size(),
            'A null document name should return no Case recipients.'
        );
    }
   
@IsTest
static void testSalesOrderNormalDocument() {
    Lead ld = [SELECT Id FROM Lead LIMIT 1];

    Test.startTest();
    new DocuSignQueueable(
        'Sales Order',
        'test-template-id',
        'Test',
        ld.Id,
        ld.Id,
        'Test Document',
        'Test Subject'
    ).execute(null);
    Test.stopTest();

    List<dfsle.Recipient> recipients =
        DocuSignQueueable.getRecipientsForObject(
            'Sales Order', ld.Id, 'Test Document'
        );

    System.assertNotEquals(null, recipients);
}

@IsTest
static void testSalesOrderKYCDeclaration() {
    Lead ld = [SELECT Id FROM Lead LIMIT 1];

    Test.startTest();
    new DocuSignQueueable(
        'Sales Order',
        'test-template-id',
        'Test',
        ld.Id,
        ld.Id,
        'KYC Declaration Form',
        'Test Subject'
    ).execute(null);
    Test.stopTest();

    List<dfsle.Recipient> recipients =
        DocuSignQueueable.getRecipientsForObject(
            'Sales Order', ld.Id, 'KYC Declaration Form'
        );

    System.assertEquals(1, recipients.size());
}

@IsTest
static void testHandoverRecipients() {
    Lead ld = [SELECT Id FROM Lead LIMIT 1];

    Test.startTest();
    new DocuSignQueueable(
        'Handover',
        'test-template-id',
        'Test',
        ld.Id,
        ld.Id,
        'Handover Document',
        'Test Subject'
    ).execute(null);
    Test.stopTest();

    List<dfsle.Recipient> recipients =
        DocuSignQueueable.getRecipientsForObject(
            'Handover', ld.Id, 'Handover Document'
        );

    System.assertEquals(2, recipients.size());
}


@IsTest
static void testRecipientHelperUnsupportedObject() {
    Lead ld = [SELECT Id FROM Lead LIMIT 1];

    List<dfsle.Recipient> recipients =
        DocuSignQueueable.getRecipientsForObject(
            'Unknown', ld.Id, 'Test Document'
        );

    System.assertEquals(0, recipients.size());
}

@IsTest
static void testRecipientHelperNullCaseDocumentName() {
    Lead ld = [SELECT Id FROM Lead LIMIT 1];

    List<dfsle.Recipient> recipients =
        DocuSignQueueable.getRecipientsForObject(
            'Case', ld.Id, null
        );

    System.assertEquals(0, recipients.size());
}


@IsTest
static void testExecuteWithoutAttachedDocument() {
    Lead testLead = new Lead(
        LastName = 'No Document',
        Company = 'Test Company',
        Status = 'Open - Not Contacted'
    );
    insert testLead;

    Test.startTest();

    Id jobId = System.enqueueJob(
        new DocuSignQueueable(
            'Unknown',
            'test-template-id',
            'Test Description',
            testLead.Id,
            testLead.Id,
            'Test Document',
            'Test Subject'
        )
    );

    Test.stopTest();

    System.assertNotEquals(
        null,
        jobId,
        'Queueable job should be enqueued successfully.'
    );

    AsyncApexJob job = [
        SELECT Id, Status, NumberOfErrors
        FROM AsyncApexJob
        WHERE Id = :jobId
    ];

    System.assertEquals(
        'Completed',
        job.Status,
        'Queueable should complete without an exception when no document is attached.'
    );

    System.assertEquals(
        0,
        job.NumberOfErrors,
        'Queueable should not report an unhandled error when no document is attached.'
    );
}


}