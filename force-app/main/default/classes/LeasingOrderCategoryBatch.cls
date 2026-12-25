/***
Class       : LeasingOrderCategoryBatch
Author      : Rushikesh Jadhav
Description : Batch class to update leasing order date category and renewal status based on contract lifecycle
TestClass   : LeasingOrderCategoryBatchTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version         Date            Details
1.      V1.0            26/10/2026      Initial Version
2.      V1.1            04/11/2026      Handled DateCategory update for Terminated leases
3.      V1.2            04/11/2026      Updated SAP sync check to consider IntegrationStatus / IntegrationMessage
4.      V1.3            04/11/2026      Supported Future Synced Renewal status update to Leased
5.      V1.4            04/11/2026      Enforced both SAP Contract ID AND Integration Status/Message as mandatory
6.      V1.5            12/11/2026      Updated Current Synced Renewal status from Occupied to Leased
7.      V1.6            13/11/2026      Added partial success (allOrNone = false) with try-finally trigger bypass and error logging
****************************************************************************************************************/
public class LeasingOrderCategoryBatch implements Database.Batchable<SObject>, Schedulable {

    private static final String STATUS_DUE_FOR_RENEWAL = 'Due for Renewal';
    private static final String STATUS_RENEWED = 'Renewed';
    private static final String STATUS_OCCUPIED = 'Occupied';
    private static final String STATUS_UNDER_RENEWAL = 'Under renewal Process';
    private static final String STATUS_LEASED = 'Leased';
    private static final String STATUS_LEASING_OFFER = 'Leasing Offer';
    private static final String STATUS_CANCELLED = 'Cancelled';
    private static final String STATUS_TERMINATED = 'Terminated';

    private static final String CATEGORY_PAST = 'Past';
    private static final String CATEGORY_CURRENT = 'Current';
    private static final String CATEGORY_FUTURE = 'Future';

    private static final String LEASE_TYPE_RENEWAL = 'Renewal';
    
    // Variable to hold specific record filter
    private Id targetRecordId;

    // Default constructor for standard runs
    public LeasingOrderCategoryBatch() {}

    // Overloaded constructor for specific record testing
    public LeasingOrderCategoryBatch(Id recordId) {
        this.targetRecordId = recordId;
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new LeasingOrderCategoryBatch(), 200);
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 
            'SELECT Id, Name, LeasingStartDate__c, LeasingEndDate__c, Status__c, DateCategory__c, ' +
            'LeaseType__c, MasterLeasingOrder__c, LeasingSAPContractId__c, IntegrationStatus__c, IntegrationMessage__c, Unit__c, ' +
            '(SELECT Id, LeasingStartDate__c, LeasingEndDate__c, Status__c, DateCategory__c, ' +
            ' LeaseType__c, LeasingSAPContractId__c, IntegrationStatus__c, IntegrationMessage__c FROM RenewalLeasingOrders__r ' +
            ' WHERE Status__c != \'' + STATUS_CANCELLED + '\' AND Status__c != \'' + STATUS_TERMINATED + '\' ' +
            ' ORDER BY CreatedDate DESC) ' +
            'FROM LeasingOrder__c ' +
            'WHERE Status__c != \'' + STATUS_CANCELLED + '\' ' +
            'AND LeasingStartDate__c != null AND LeasingEndDate__c != null';

        if (targetRecordId != null) {
            query += ' AND Id = :targetRecordId';
        }

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<LeasingOrder__c> scope) {
        Date todayDate = Date.today();
        Map<Id, LeasingOrder__c> ordersToUpdate = new Map<Id, LeasingOrder__c>();

        for (LeasingOrder__c order : scope) {
            String targetCategory = '';
            String targetStatus = order.Status__c;

            if (order.LeasingEndDate__c < todayDate) {
                targetCategory = CATEGORY_PAST;
            } else if (order.LeasingStartDate__c <= todayDate && order.LeasingEndDate__c >= todayDate) {
                targetCategory = CATEGORY_CURRENT;
            } else if (order.LeasingStartDate__c > todayDate) {
                targetCategory = CATEGORY_FUTURE;
            }

            // Terminated Leases: Status remains Terminated, only update DateCategory
            if (order.Status__c == STATUS_TERMINATED) {
                if (order.DateCategory__c != targetCategory) {
                    order.DateCategory__c = targetCategory;
                    ordersToUpdate.put(order.Id, order);
                }
                continue;
            }

            List<LeasingOrder__c> activeRenewals = order.RenewalLeasingOrders__r;
            Boolean hasRenewal = (activeRenewals != null && !activeRenewals.isEmpty());
            LeasingOrder__c latestRenewal = hasRenewal ? activeRenewals[0] : null;

            if (targetCategory == CATEGORY_PAST) {
                if (!hasRenewal) {
                    targetStatus = STATUS_DUE_FOR_RENEWAL;
                } else {
                    Boolean isRenewalSynced = isRecordSyncedWithSAP(latestRenewal);
                    Boolean isRenewalActive = (latestRenewal.LeasingStartDate__c <= todayDate && latestRenewal.LeasingEndDate__c >= todayDate);

                    if (isRenewalSynced && isRenewalActive) {
                        targetStatus = STATUS_RENEWED;
                    } else if (!isRenewalSynced) {
                        targetStatus = STATUS_DUE_FOR_RENEWAL;
                    }
                }
            } else if (targetCategory == CATEGORY_CURRENT) {
                Boolean isRenewalRecord = (order.LeaseType__c == LEASE_TYPE_RENEWAL || order.MasterLeasingOrder__c != null);
                Boolean isSyncedWithSAP = isRecordSyncedWithSAP(order);

                if (isRenewalRecord) {
                    if (isSyncedWithSAP) {
                        targetStatus = STATUS_LEASED;
                    } else if (order.Status__c == STATUS_LEASING_OFFER || order.Status__c == STATUS_UNDER_RENEWAL) {
                        targetStatus = STATUS_UNDER_RENEWAL;
                    }
                } else {
                    if (order.Status__c == STATUS_LEASING_OFFER || order.Status__c == STATUS_OCCUPIED || order.Status__c == STATUS_LEASED) {
                        targetStatus = STATUS_LEASED;
                    }
                }
            } else if (targetCategory == CATEGORY_FUTURE) {
                Boolean isSyncedWithSAP = isRecordSyncedWithSAP(order);
                if (isSyncedWithSAP) {
                    targetStatus = STATUS_LEASED;
                }
            }

            if (order.DateCategory__c != targetCategory || order.Status__c != targetStatus) {
                order.DateCategory__c = targetCategory;
                order.Status__c = targetStatus;
                ordersToUpdate.put(order.Id, order);
            }
        }

        if (!ordersToUpdate.isEmpty()) {
            LeasingOrderTriggerHandler.isTriggerDisabled = true;
            try {
                Database.SaveResult[] saveResults = Database.update(ordersToUpdate.values(), false);
                for (Integer i = 0; i < saveResults.size(); i++) {
                    if (!saveResults[i].isSuccess()) {
                        for (Database.Error err : saveResults[i].getErrors()) {
                            System.debug(LoggingLevel.ERROR, 'LeasingOrderCategoryBatch error on record ' + ordersToUpdate.values()[i].Id + ': ' + err.getStatusCode() + ' - ' + err.getMessage());
                        }
                    }
                }
            } finally {
                LeasingOrderTriggerHandler.isTriggerDisabled = false;
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
    }

    private static Boolean isRecordSyncedWithSAP(LeasingOrder__c order) {
        if (order == null) {
            return false;
        }

        // Both SAP Contract ID AND Integration Success are mandatory
        Boolean hasContractId = String.isNotBlank(order.LeasingSAPContractId__c);
        if (!hasContractId) {
            return false;
        }

        Boolean hasSuccessStatus = (order.IntegrationStatus__c == 'Success');
        Boolean hasSuccessMessage = (String.isNotBlank(order.IntegrationMessage__c) && 
            (order.IntegrationMessage__c.containsIgnoreCase('Renewed') || 
             order.IntegrationMessage__c.containsIgnoreCase('Updated') || 
             order.IntegrationMessage__c.containsIgnoreCase('Successfully') || 
             order.IntegrationMessage__c.containsIgnoreCase('Success')));

        return (hasSuccessStatus || hasSuccessMessage);
    }
}