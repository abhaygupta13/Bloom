/*
* @Author : Bloom Holding
* @CreatedDate : 28 APRIL 2025
* @Description : Sales Order object CDC trigger helper
*/
/*****************************************************************************************************
* Version       Author      	Date             Comment                                                                       
* 1.0           Anjaneya   	    28April2025      initial draft
*****************************************************************************************************/
public without sharing class SalesOrderAsyncTriggerHelper {
    private static final string INTEGRATION_STATUS_IN_PROGRESS { get { return 'In Progress'; } }
    private static final string SALES_ORDER_MULE_STATUS_DEV_NEW { get { return 'DEV_NEW'; } }
    private static final string SALES_ORDER_MULE_STATUS_DEV_SALES_OFFER_GENERATED { get { return 'DEV_SALES_OFFER_GENERATED'; } }
    private static final string SALES_ORDER_MULE_STATUS_DEV_RESERVATION_AGREEMENT_SIGNED { get { return 'DEV_RESERVATION_AGREEMENT_SIGNED'; } }
    private static final string SALES_ORDER_MULE_STATUS_DEV_SPA_SIGNED { get { return 'DEV_SPA_SIGNED'; } }
    private static final string SALES_ORDER_ADHA_STATUS_DEV_NEW { get { return 'Dev New'; } }
    private static final string SALES_ORDER_ADHA_STATUS_DEV_SALES_OFFER_GENERATED { get { return 'Dev Sales Offer Generated	'; } }
    private static final string SALES_ORDER_ADHA_STATUS_DEV_RESERVATION_AGREEMENT_SIGNED { get { return 'Dev Reservation Agreement Signed'; } }
    private static final string SALES_ORDER_ADHA_STATUS_DEV_SPA_SIGNED { get { return 'Dev SPA Signed'; } }
    private static final String TEMPLATE_BOOKING_CONFIRMATION {get { return 'Booking Confirmation'; }}
    private static final String MTD_SALES_ORDER_CANCELLATION_EMAIL_TEMPLATE {get { return 'CustomerUnitCancellation'; }}
    private static final string MTD_OWE_NO_REPLY_BLOOM_EMAIL_ID { get { return 'BloomNoReplyOWEmailId'; } }
    private static final String MTD_ADHA_CC_EMAIL_ADDRESSES = 'ADHALeadCCEmailAddresses';

   public static void createIntegrationRecord(List<Id> adhaSalesOrderIdsList)
    {           
        SalesOrderService objsalesOrderService = SalesOrderService.getInstance();
        Set<Id> salesOrderIdSet = new Set<Id>();
        salesOrderIdSet.addAll(adhaSalesOrderIdsList);
        List<IntegrationRecord__c> integrationRecordsToInsert = new List<IntegrationRecord__c>();
        List<SalesOrder__c> salesOrderList = objsalesOrderService.getADHASalesOrders(salesOrderIdSet);
        List<SalesOrder__c> updSalesOrderList = new List<SalesOrder__c>();
        for(SalesOrder__c salesOrder : salesOrderList ){
            if((salesOrder.Status__c == 'Booked' && salesOrder.SubStatus__c == 'Pending with Sales Manager')
                || (salesOrder.Status__c == 'Booked' && salesOrder.SubStatus__c == 'Reservation Form Under Customer Signature')
                || (salesOrder.Status__c == 'Reserved' && salesOrder.SubStatus__c == 'Bloom Signed Reservation Form')
                || (salesOrder.Status__c == 'Sold' && salesOrder.SubStatus__c == 'Bloom Signed SPA')
                || (salesOrder.Status__c == 'Book Cancelled' && salesOrder.SubStatus__c == 'Cancellation Completed')){

                    //Prepare Integration record here.. 
                    integrationRecordsToInsert.add(objsalesOrderService.prepareIntegrationRecord(salesOrder));
                    Map<String,String> statusValueMappings = new Map<String, String>{
                        SALES_ORDER_MULE_STATUS_DEV_NEW => SALES_ORDER_ADHA_STATUS_DEV_NEW,
                            SALES_ORDER_MULE_STATUS_DEV_SALES_OFFER_GENERATED =>  SALES_ORDER_ADHA_STATUS_DEV_SALES_OFFER_GENERATED,
                            SALES_ORDER_MULE_STATUS_DEV_RESERVATION_AGREEMENT_SIGNED => SALES_ORDER_ADHA_STATUS_DEV_RESERVATION_AGREEMENT_SIGNED,
                            SALES_ORDER_MULE_STATUS_DEV_SPA_SIGNED => SALES_ORDER_ADHA_STATUS_DEV_SPA_SIGNED
                            };
                    String adhaStatusVar = statusValueMappings.get(objsalesOrderService.prepareIntegrationRecord(salesOrder).Param2__c);  //Param2__c is the Status vaue we send to Mule                             
                    updSalesOrderList.add(new SalesOrder__c(id=salesOrder.id,ADHAIntegrationStatus__c=INTEGRATION_STATUS_IN_PROGRESS,
                    ADHAStatus__c = adhaStatusVar ,ADHASalesOrderLastIntegrateddate__c=DateTime.now().addHours(4)));
            }
        }
        objsalesOrderService.updateSalesOrdersWithoutTrigger(updSalesOrderList);
        IntegrationRecordService integService = IntegrationRecordService.getInstance();
        System.debug('integrationRecordsToInsert::'+integrationRecordsToInsert.isEmpty());
        integService.insertIntegrationRecords(integrationRecordsToInsert);
    }
    
    /**
* Sends mobile app push notifications for the provided Sales Order records based on the specified notification type.
* Retrieves the Sales Orders and corresponding push notification template,
* prepares the required dynamic template values for each Sales Order,
* creates the push notification records, and inserts them in bulk.
*
* @param salesOrderIds    Set of SalesOrder__c record IDs for which push notifications need to be created.
* @param notificationType Notification type used to identify the corresponding PushNotificationTemplate__c record.
*/
    public static void sendMobilAppPushNotification(Set<Id> salesOrderIds, String notificationType) {
        SalesOrderService salesOrderService = SalesOrderService.getInstance();
        List<SalesOrder__c> salesOrders = salesOrderService.getSalesOrdersByIds(new Set<Id>(salesOrderIds));
        
        PushNotificationService objPushNotificationService = PushNotificationService.getInstance();
        List<PushNotification__c> pushNotificationRecords = new List<PushNotification__c>();
        List<String> pushNotificationRecordValues = new List<String>();
        NotificationService objNotificationService = NotificationService.getInstance();
        
        Map<String, PushNotificationTemplate__c> templateMap = objNotificationService.getPushNotificationTemplates(
            new Set<String>{ notificationType }
        );
        
        for (SalesOrder__c salesOrder : salesOrders) {
            List<String> notificationValues = getPushNotificationValues(salesOrder, notificationType);
            pushNotificationRecords.add(
                objPushNotificationService.getPushNotificationRecord(salesOrder,templateMap.get(notificationType), notificationValues));
        }
        objPushNotificationService.insertPushNotifications(pushNotificationRecords);
    }
    
    /**
* Prepares the dynamic placeholder values required for the selected push notification template for a Sales Order.
* For booking form expiry reminders, the expiry date is derived by adding 14 days to BookingDate__c. The method adds values only when the Sales Order
* satisfies the condition for the corresponding reminder notification.
*
* The order of the returned values must match the placeholder order configured in PushNotificationTemplate__c.
*
* @param salesOrder       SalesOrder__c record containing the data required for the notification.
* @param notificationType Notification type used to determine which dynamic values should be populated.
* @return List<String> Dynamic values to replace the placeholders in the push notification template.
*/
    private static List<String> getPushNotificationValues(SalesOrder__c salesOrder, String notificationType) {
        List<String> notificationValues = new List<String>();
        
        Date expiryDate = salesOrder.BookingDate__c.addDays(14);
        Integer daysRemaining = Date.today().daysBetween(expiryDate);
        Boolean isFirstReminder = (notificationType == 'Expiry Booking Form - 1st Reminder 14 days') && daysRemaining == 14;
        Boolean isSecondReminder = (notificationType == 'Expiry Booking Form - 2nd Reminder 7 days') && daysRemaining == 7;
        
        if (notificationType == 'Unit Registered & SPA Fully Executed') {
            notificationValues.add(salesOrder.UnitNumber__c);
        } else if (salesOrder.BookingDate__c != null) {
            if (isFirstReminder || isSecondReminder) {
                notificationValues.add(salesOrder.UnitNumber__c);
                notificationValues.add(String.valueOf(expiryDate));
            } else if (notificationType == 'Booking Form Expiry - Final Reminder' && daysRemaining == 0) {
                notificationValues.add(salesOrder.UnitNumber__c);
            }
        }
        return notificationValues;
    }
    /**
* Sends Booking Confirmation push notifications for Sales Orders
* whose Status has changed to Booked.
*/
    public static void sendBookingConfirmationPushNotification(List<Id> salesOrderIds) {
        system.debug('salesOrderIds-->'+salesOrderIds);
        SalesOrderService salesOrderService = SalesOrderService.getInstance();
        PushNotificationService objPushNotificationService = PushNotificationService.getInstance();
        List<PushNotification__c> pushNotificationRecords = new List<PushNotification__c>();
        NotificationService objNotificationService = NotificationService.getInstance();
        
        Set<Id> salesOrderIdSet = new Set<Id>();
        salesOrderIdSet.addAll(salesOrderIds);
        List<SalesOrder__c> salesOrderList = salesOrderService.getSalesOrdersByIds(salesOrderIdSet);
        
        Set<Id> opportunityIds = new Set<Id>();
        
        for (SalesOrder__c so : salesOrderList) {
            if (so.Opportunity__c != null) {
                opportunityIds.add(so.Opportunity__c);
            }
        }
        
        Map<Id, Opportunity> opportunityDetailsMap = OpportunityService.getInstance().getOpportunityDetailsMapbyIds(opportunityIds);
        
        Set<String> templateNames = new Set<String>{TEMPLATE_BOOKING_CONFIRMATION};
            Map<String, PushNotificationTemplate__c> templateMap = objNotificationService.getPushNotificationTemplates(templateNames);
        
        
        for (SalesOrder__c salesOrder : salesOrderList) {
            Opportunity opp = opportunityDetailsMap.get(salesOrder.Opportunity__c);
            if(opp!=null){
                List<String> values = new List<String>{salesOrder.UnitCode__c,salesOrder.ProjectName__c};
                    PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(salesOrder, templateMap.get(TEMPLATE_BOOKING_CONFIRMATION),values);
                pushNotification.Contact__c = opp.BrokerAgentContact__c;
                pushNotificationRecords.add(pushNotification);
            }
        }
        
        objPushNotificationService.insertPushNotifications(pushNotificationRecords);
        
    }

     /**
 * @description Sends booking cancellation email notifications to customers when their Sales Order status changes to 'Book Cancelled'.
 *              Retrieves Sales Order details, renders the configured email template, replaces the Unit Name placeholder, and sends
 *              the email using the configured Organization-Wide Email Address.
 *
 * @param salesOrderIds List of Sales Order record IDs for which cancellation emails are sent.
 */
    public static void sendEmailNotification(List<Id> salesOrderIds) {
        MetadataService objMetadataService = MetadataService.getInstance();
        EmailService objEmailService = EmailService.getInstance();

        Id emailTemplateId = objMetadataService.getAppSettingTextValue(MTD_SALES_ORDER_CANCELLATION_EMAIL_TEMPLATE);
        Id noReplyBloomOWDId = objMetadataService.getAppSettingTextValue(MTD_OWE_NO_REPLY_BLOOM_EMAIL_ID);

        if(emailTemplateId != null) {
            EmailTemplate emailTemplate = objEmailService.getEmailTemplateById(emailTemplateId);
            List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
            String adhaCCEMailAddressTextValue  = objMetadataService.getAppSettingTextValue('ADHALeadCCEmailAddresses');
            List<String> adhaCCEmailAddressList = String.isNotBlank(adhaCCEMailAddressTextValue) ? adhaCCEMailAddressTextValue.trim().split(',') : new List<String>();

            List<SalesOrder__c> salesOrderList = SalesOrderService.getInstance().getSalesOrdersByIds(new Set<Id>(salesOrderIds));

            for(SalesOrder__c salesOrder : salesOrderList) {
                if(salesOrder.ADHAApplicationNumber__c != null && salesOrder.Account__r != null && salesOrder.Account__r.PersonContactId != null && salesOrder.Unit__r != null) {
                    String unitName = String.isNotBlank(salesOrder.Unit__r.Name) ? salesOrder.Unit__r.Name : '';
                    String body = emailTemplate.HtmlValue.replace('[Unit_Name]', unitName);
                    
                    Messaging.SingleEmailMessage singleEmailMessage = objEmailService.getSingleEmailMessage(null, null, salesOrder.Account__r.PersonContactId, emailTemplate.Subject, body, noReplyBloomOWDId, adhaCCEmailAddressList, null);
                    singleEmailMessage.setTreatTargetObjectAsRecipient(true);
                    singleEmailMessage.setSaveAsActivity(true);
                    emailList.add(singleEmailMessage);
                }
            }
            objEmailService.sendEmail(emailList);
        }
    }
}