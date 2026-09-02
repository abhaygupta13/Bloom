public class PushNotificationTriggerHelper {
    public static void createIntegrationRecords(List<Push_Notification__c> newList){
        List<IntegrationRecord__c> integrationRecords = new List<IntegrationRecord__c>();
        for (Push_Notification__c pushNotification : newList) {
            IntegrationRecord__c integrationRecord = new IntegrationRecord__c();
            integrationRecord.Type__c = 'PUSH_NOTIFICATION_INTEGRATION';
            integrationRecord.Action__c = 'Insert';
            integrationRecord.ObjectAPIName__c = pushNotification.Object_API_Name__c;
            integrationRecord.RecordId__c = pushNotification.RecordId__c;
            integrationRecord.Param1__c = pushNotification.SenderBloomPartnersID__c;
            integrationRecord.Param2__c = pushNotification.Title__c;
            integrationRecord.Param3__c = pushNotification.Body__c;
            integrationRecord.Param4__c = pushNotification.NotificationType__c;
            integrationRecord.LongTextParam1__c = JSON.serialize(new List<String>{pushNotification.Contact__c});
            integrationRecords.add(integrationRecord);
        }
        if (!integrationRecords.isEmpty()) {
            insert integrationRecords;
        }
        
    }
    
}