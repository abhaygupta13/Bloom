/***
Class       : LeasingTaxInvoiceNotificationService
Author      : Rushikesh Jadhav
Description : Service class to evaluate receipt allocations, SAP sync events,
              and query data for automated Tax Invoice emails (Retail and Commercial).
TestClass   : LeasingTaxInvoiceNotificationTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version    Date          Details
1.      V1.0       23/09/2026    Initial Version (Phase 1 Automated Tax Invoice Notification)
2.      V1.1       29/09/2026    Included Residential property usage as per business requirement
3.      V1.2       01/10/2026    Refactored to Bloom Service Layer pattern (encapsulated queries & singleton)
4.      V1.3       02/10/2026    Restricted daily batch query strictly to TODAY (DueDate__c = TODAY) to prevent historical records processing
5.      V1.4       06/10/2026    Restricted to Commercial & Retail only (Residential excluded). Direct tenant recipient routing.
6.      V1.5       02/11/2026    Excluded Terminated and Cancelled Leasing Orders. Enabled Residential Tax Invoices ONLY when Tax/VAT is applicable (isVATApplied__c = true). Added Owner.Email for residential CC routing.
7.      V1.6       10/11/2026    Historical Cutoff Date Guard (TaxInvoiceCutoffDate): Exclude pre-automation schedules and other charges (DueDate < CutoffDate) from receipt allocation and late SAP sync to prevent duplicate invoicing of legacy contracts.
8.      V1.7       24/11/2026    Allowed Other Charges (Checkout Damage, Penalties, Overstay, etc.) on Terminated Leasing Orders, while strictly preserving Terminated exclusion on Payment Plan Schedules (Rent).
9.      V1.8       24/11/2026    Added 'Car Wash' to ELIGIBLE_PROPERTY_USAGES for automated Tax Invoice processing on commercial car wash contracts.
10.     V1.9       26/11/2026    Added Daily Monitoring & Failure Notification Alert service to notify Kannan & Mohanakannan of automated Tax Invoice execution status, mature vs sent counts, and detailed failed records table.
11.     V2.0       17/12/2026    Receipt allocation path: Other Charges trigger the Tax Invoice only when DueDate__c = TODAY (Kannan, 17-Dec). Past-due charges cleared later (e.g. by Auto Clearance) no longer send an email.
12.     V2.1       18/12/2026    Receipt allocation path: same DueDate__c = TODAY check for Payment Plans (matches the daily batch). Cutoff date unchanged.
13.     V2.2       18/12/2026    Daily summary / failure report: Leasing Orders 'Under renewal Process' are no longer listed as failed (renewal not yet in SAP). Email sending queries unchanged.
****************************************************************************************************************/
public inherited sharing class LeasingTaxInvoiceNotificationService {

    private static LeasingTaxInvoiceNotificationService instance;

    @TestVisible
    private static Date testCutoffDateOverride = null;

    private static final Set<String> ELIGIBLE_PROPERTY_USAGES = new Set<String>{
        'Retail', 'Commercial', 'Car Wash'
    };

    private LeasingTaxInvoiceNotificationService() {}

    public static LeasingTaxInvoiceNotificationService getInstance() {
        if (instance == null) {
            instance = new LeasingTaxInvoiceNotificationService();
        }
        return instance;
    }

    /**
     * Get the historical cutoff date for automated Tax Invoice notification.
     * Records with DueDate__c strictly before this cutoff date are excluded from
     * automated email notifications upon receipt allocation and late SAP sync.
     */
    public static Date getTaxInvoiceCutoffDate() {
        if (testCutoffDateOverride != null) {
            return testCutoffDateOverride;
        }
        try {
            String cutoffStr = Label.TaxInvoiceCutoffDate;
            if (String.isNotBlank(cutoffStr)) {
                return Date.valueOf(cutoffStr.trim());
            }
        } catch (Exception ex) {
            System.debug(LoggingLevel.WARN, 'Invalid TaxInvoiceCutoffDate label: ' + ex.getMessage());
        }
        return Date.newInstance(2026, 9, 1);
    }

    // =========================================================================
    // SELECTOR / QUERY METHODS (Service Layer Pattern)
    // =========================================================================

    /**
     * Query PaymentPlanSchedule records with parent LeasingOrder details for Tax Invoice generation.
     */
    public List<PaymentPlanSchedule__c> getSchedulesForTaxInvoice(Set<Id> scheduleIds) {
        if (scheduleIds == null || scheduleIds.isEmpty()) {
            return new List<PaymentPlanSchedule__c>();
        }
        Date cutoffDate = getTaxInvoiceCutoffDate();
        return [
            SELECT Id, Name, RefDocno__c, Amount__c, TotalInstallmentAmount__c, DueDate__c,
                   PaymentStartDate__c, Schedule_End_Date__c, IsTaxInvoiceSent__c, isVATApplied__c,
                   LeasingOrder__r.Name,
                   LeasingOrder__r.PropertyUsage__c,
                   LeasingOrder__r.Project__r.Leasing_Company__r.Name,
                   LeasingOrder__r.Owner.Email,
                   LeasingOrder__r.Account__c,
                   LeasingOrder__r.Account__r.Name,
                   LeasingOrder__r.Account__r.IsPersonAccount,
                   LeasingOrder__r.Account__r.PersonContactId,
                   LeasingOrder__r.Account__r.CompanyEmail__c,
                   LeasingOrder__r.Account__r.Email__c
            FROM PaymentPlanSchedule__c
            WHERE Id IN :scheduleIds
            AND IsTaxInvoiceSent__c = false
            AND RefDocno__c != null
            AND (DueDate__c = null OR DueDate__c >= :cutoffDate)
            AND LeasingOrder__r.Status__c NOT IN ('Terminated', 'Cancelled')
            AND LeasingOrder__r.Lease_Terminated__c != true
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
        ];
    }

    /**
     * Query LeasingOrdersOtherCharges records with parent LeasingOrder details for Tax Invoice generation.
     */
    public List<LeasingOrdersOtherCharges__c> getOtherChargesForTaxInvoice(Set<Id> otherChargeIds) {
        if (otherChargeIds == null || otherChargeIds.isEmpty()) {
            return new List<LeasingOrdersOtherCharges__c>();
        }
        Date cutoffDate = getTaxInvoiceCutoffDate();
        return [
            SELECT Id, Name, RefDocno__c, TotalAmount__c, ChargeAmount__c, DueDate__c, Type__c,
                   IsTaxInvoiceSent__c, isVATApplied__c,
                   LeasingOrder__r.Name,
                   LeasingOrder__r.PropertyUsage__c,
                   LeasingOrder__r.Project__r.Leasing_Company__r.Name,
                   LeasingOrder__r.Owner.Email,
                   LeasingOrder__r.Account__c,
                   LeasingOrder__r.Account__r.Name,
                   LeasingOrder__r.Account__r.IsPersonAccount,
                   LeasingOrder__r.Account__r.PersonContactId,
                   LeasingOrder__r.Account__r.CompanyEmail__c,
                   LeasingOrder__r.Account__r.Email__c
            FROM LeasingOrdersOtherCharges__c
            WHERE Id IN :otherChargeIds
            AND IsTaxInvoiceSent__c = false
            AND RefDocno__c != null
            AND (DueDate__c = null OR DueDate__c >= :cutoffDate)
            AND LeasingOrder__r.Status__c != 'Cancelled'
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
        ];
    }

    /**
     * Query basic schedule info for monitoring and failure alerts (even if RefDoc is null).
     */
    public List<PaymentPlanSchedule__c> getSchedulesForMonitoring(Set<Id> scheduleIds) {
        if (scheduleIds == null || scheduleIds.isEmpty()) {
            return new List<PaymentPlanSchedule__c>();
        }
        return [
            SELECT Id, Name, RefDocno__c, Amount__c, DueDate__c,
                   LeasingOrder__c,
                   LeasingOrder__r.Name,
                   LeasingOrder__r.Account__r.Name
            FROM PaymentPlanSchedule__c
            WHERE Id IN :scheduleIds
        ];
    }

    /**
     * Query basic other charge info for monitoring and failure alerts (even if RefDoc is null).
     */
    public List<LeasingOrdersOtherCharges__c> getOtherChargesForMonitoring(Set<Id> chargeIds) {
        if (chargeIds == null || chargeIds.isEmpty()) {
            return new List<LeasingOrdersOtherCharges__c>();
        }
        return [
            SELECT Id, Name, RefDocno__c, TotalAmount__c, DueDate__c, Type__c,
                   LeasingOrder__c,
                   LeasingOrder__r.Name,
                   LeasingOrder__r.Account__r.Name
            FROM LeasingOrdersOtherCharges__c
            WHERE Id IN :chargeIds
        ];
    }

    /**
     * Query LeasingReceiptAllocation records with related schedule and other charge details.
     */
    public List<LeasingReceiptAllocation__c> getAllocationsForTaxInvoice(Set<Id> allocIds) {
        if (allocIds == null || allocIds.isEmpty()) {
            return new List<LeasingReceiptAllocation__c>();
        }
        return [
            SELECT Id, PaymentPlanSchedule__c, LeasingOrderOtherCharges__c,
                   PaymentPlanSchedule__r.DueDate__c,
                   PaymentPlanSchedule__r.RefDocno__c,
                   PaymentPlanSchedule__r.IsTaxInvoiceSent__c,
                   PaymentPlanSchedule__r.isVATApplied__c,
                   LeasingOrderOtherCharges__r.DueDate__c,
                   LeasingOrderOtherCharges__r.RefDocno__c,
                   LeasingOrderOtherCharges__r.IsTaxInvoiceSent__c,
                   LeasingOrderOtherCharges__r.isVATApplied__c,
                   LeasingOrder__r.PropertyUsage__c,
                   AmountApplied__c, Unapply__c
            FROM LeasingReceiptAllocation__c
            WHERE Id IN :allocIds
            AND AmountApplied__c > 0
            AND Unapply__c != true
            AND LeasingOrder__r.Status__c != 'Cancelled'
            AND (
                (PaymentPlanSchedule__c != null AND LeasingOrder__r.Status__c != 'Terminated' AND LeasingOrder__r.Lease_Terminated__c != true)
                OR LeasingOrderOtherCharges__c != null
            )
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR LeasingOrder__r.PropertyUsage__c = 'Residential'
            )
        ];
    }

    /**
     * Filter PaymentPlanSchedule IDs by eligible property usage and unsent status.
     */
    public Set<Id> getEligibleScheduleIds(Set<Id> scheduleIds) {
        Set<Id> eligibleIds = new Set<Id>();
        if (scheduleIds == null || scheduleIds.isEmpty()) {
            return eligibleIds;
        }
        Date cutoffDate = getTaxInvoiceCutoffDate();
        for (PaymentPlanSchedule__c pps : [
            SELECT Id FROM PaymentPlanSchedule__c
            WHERE Id IN :scheduleIds
            AND (DueDate__c = null OR DueDate__c >= :cutoffDate)
            AND LeasingOrder__r.Status__c NOT IN ('Terminated', 'Cancelled')
            AND LeasingOrder__r.Lease_Terminated__c != true
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
            AND IsTaxInvoiceSent__c = false
        ]) {
            eligibleIds.add(pps.Id);
        }
        return eligibleIds;
    }

    /**
     * Filter LeasingOrdersOtherCharges IDs by eligible property usage and unsent status.
     */
    public Set<Id> getEligibleOtherChargeIds(Set<Id> chargeIds) {
        Set<Id> eligibleIds = new Set<Id>();
        if (chargeIds == null || chargeIds.isEmpty()) {
            return eligibleIds;
        }
        Date cutoffDate = getTaxInvoiceCutoffDate();
        for (LeasingOrdersOtherCharges__c oc : [
            SELECT Id FROM LeasingOrdersOtherCharges__c
            WHERE Id IN :chargeIds
            AND (DueDate__c = null OR DueDate__c >= :cutoffDate)
            AND LeasingOrder__r.Status__c != 'Cancelled'
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
            AND IsTaxInvoiceSent__c = false
        ]) {
            eligibleIds.add(oc.Id);
        }
        return eligibleIds;
    }

    /**
     * Query PaymentPlanSchedule IDs where DueDate__c = TODAY, SAP synced, and not yet sent.
     */
    public Set<Id> getDueScheduleIds(Integer queryLimit) {
        Set<Id> scheduleIds = new Set<Id>();
        Integer lmt = (queryLimit != null && queryLimit > 0) ? queryLimit : 50;
        for (PaymentPlanSchedule__c pps : [
            SELECT Id FROM PaymentPlanSchedule__c
            WHERE DueDate__c = TODAY
            AND RefDocno__c != null
            AND IsTaxInvoiceSent__c = false
            AND LeasingOrder__r.Status__c NOT IN ('Terminated', 'Cancelled')
            AND LeasingOrder__r.Lease_Terminated__c != true
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
            LIMIT :lmt
        ]) {
            scheduleIds.add(pps.Id);
        }
        return scheduleIds;
    }

    /**
     * Query LeasingOrdersOtherCharges IDs where DueDate__c = TODAY, SAP synced, and not yet sent.
     */
    public Set<Id> getDueOtherChargeIds(Integer queryLimit) {
        Set<Id> chargeIds = new Set<Id>();
        Integer lmt = (queryLimit != null && queryLimit > 0) ? queryLimit : 50;
        for (LeasingOrdersOtherCharges__c oc : [
            SELECT Id FROM LeasingOrdersOtherCharges__c
            WHERE DueDate__c = TODAY
            AND RefDocno__c != null
            AND IsTaxInvoiceSent__c = false
            AND LeasingOrder__r.Status__c != 'Cancelled'
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
            LIMIT :lmt
        ]) {
            chargeIds.add(oc.Id);
        }
        return chargeIds;
    }

    /**
     * Query PaymentPlanSchedule IDs where DueDate__c = TODAY, eligible, but RefDocno__c is null (SAP pending).
     */
    public Set<Id> getDueSchedulesMissingRefDoc(Integer queryLimit) {
        Set<Id> scheduleIds = new Set<Id>();
        Integer lmt = (queryLimit != null && queryLimit > 0) ? queryLimit : 50;
        for (PaymentPlanSchedule__c pps : [
            SELECT Id FROM PaymentPlanSchedule__c
            WHERE DueDate__c = TODAY
            AND RefDocno__c = null
            AND IsTaxInvoiceSent__c = false
            AND LeasingOrder__r.Status__c NOT IN ('Terminated', 'Cancelled', 'Under renewal Process')
            AND LeasingOrder__r.Lease_Terminated__c != true
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
            LIMIT :lmt
        ]) {
            scheduleIds.add(pps.Id);
        }
        return scheduleIds;
    }

    /**
     * Query LeasingOrdersOtherCharges IDs where DueDate__c = TODAY, eligible, but RefDocno__c is null (SAP pending).
     */
    public Set<Id> getDueOtherChargesMissingRefDoc(Integer queryLimit) {
        Set<Id> chargeIds = new Set<Id>();
        Integer lmt = (queryLimit != null && queryLimit > 0) ? queryLimit : 50;
        for (LeasingOrdersOtherCharges__c oc : [
            SELECT Id FROM LeasingOrdersOtherCharges__c
            WHERE DueDate__c = TODAY
            AND RefDocno__c = null
            AND IsTaxInvoiceSent__c = false
            AND LeasingOrder__r.Status__c NOT IN ('Cancelled', 'Under renewal Process')
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
            LIMIT :lmt
        ]) {
            chargeIds.add(oc.Id);
        }
        return chargeIds;
    }

    // =========================================================================
    // BUSINESS LOGIC / EVENT HANDLERS
    // =========================================================================

    /**
     * Static entry point: Called from LeasingReceiptAllocationTriggerHandler.afterInsert.
     */
    public static void processAllocations(List<LeasingReceiptAllocation__c> newAllocations) {
        getInstance().handleAllocations(newAllocations);
    }

    /**
     * Instance handler for Receipt Allocations.
     */
    public void handleAllocations(List<LeasingReceiptAllocation__c> newAllocations) {
        if (newAllocations == null || newAllocations.isEmpty()) {
            return;
        }

        Set<Id> allocIds = new Set<Id>();
        for (LeasingReceiptAllocation__c a : newAllocations) {
            if (a.Id != null) {
                allocIds.add(a.Id);
            }
        }

        if (allocIds.isEmpty()) {
            return;
        }

        Set<Id> scheduleIds = new Set<Id>();
        Set<Id> otherChargeIds = new Set<Id>();
        Date cutoffDate = getTaxInvoiceCutoffDate();

        List<LeasingReceiptAllocation__c> allocations = getAllocationsForTaxInvoice(allocIds);
        for (LeasingReceiptAllocation__c alloc : allocations) {
            String usage = alloc.LeasingOrder__r?.PropertyUsage__c;
            Boolean isUsageEligible = (usage == 'Retail' || usage == 'Commercial' || usage == 'Car Wash');

            if (alloc.PaymentPlanSchedule__c != null &&
                String.isNotBlank(alloc.PaymentPlanSchedule__r.RefDocno__c) &&
                !alloc.PaymentPlanSchedule__r.IsTaxInvoiceSent__c) {
                try {
                    if (alloc.PaymentPlanSchedule__r.DueDate__c != null && alloc.PaymentPlanSchedule__r.DueDate__c < cutoffDate) {
                        continue;
                    }
                } catch (Exception ex) {}
                // V2.1: on allocation, a Payment Plan sends only when it is due today (same as daily batch)
                if (alloc.PaymentPlanSchedule__r.DueDate__c != Date.today()) {
                    continue;
                }
                if (isUsageEligible || (usage == 'Residential' && alloc.PaymentPlanSchedule__r.isVATApplied__c == true)) {
                    scheduleIds.add(alloc.PaymentPlanSchedule__c);
                }
            } else if (alloc.LeasingOrderOtherCharges__c != null &&
                String.isNotBlank(alloc.LeasingOrderOtherCharges__r.RefDocno__c) &&
                !alloc.LeasingOrderOtherCharges__r.IsTaxInvoiceSent__c) {
                try {
                    if (alloc.LeasingOrderOtherCharges__r.DueDate__c != null && alloc.LeasingOrderOtherCharges__r.DueDate__c < cutoffDate) {
                        continue;
                    }
                } catch (Exception ex) {}
                // V2.0: on allocation, an Other Charge sends only when it is due today
                if (alloc.LeasingOrderOtherCharges__r.DueDate__c != Date.today()) {
                    continue;
                }
                if (isUsageEligible || (usage == 'Residential' && alloc.LeasingOrderOtherCharges__r.isVATApplied__c == true)) {
                    otherChargeIds.add(alloc.LeasingOrderOtherCharges__c);
                }
            }
        }

        enqueueTaxInvoiceEmailJob(scheduleIds, otherChargeIds);
    }

    /**
     * Static entry point: Called from LeasingPaymentScheduleTriggerHelper when SAP syncs RefDocno__c.
     */
    public static void processLateScheduleSync(List<PaymentPlanSchedule__c> newList, Map<Id, PaymentPlanSchedule__c> oldMap) {
        getInstance().handleLateScheduleSync(newList, oldMap);
    }

    /**
     * Instance handler for Late Payment Schedule Sync.
     */
    public void handleLateScheduleSync(List<PaymentPlanSchedule__c> newList, Map<Id, PaymentPlanSchedule__c> oldMap) {
        if (newList == null || oldMap == null) {
            return;
        }

        Date cutoffDate = getTaxInvoiceCutoffDate();
        Set<Id> scheduleIds = new Set<Id>();
        for (PaymentPlanSchedule__c pps : newList) {
            try {
                if (pps.DueDate__c != null && pps.DueDate__c < cutoffDate) {
                    continue;
                }
            } catch (Exception ex) {}
            PaymentPlanSchedule__c oldPps = oldMap.get(pps.Id);
            Boolean isDueDateEligible = true;
            try {
                if (pps.DueDate__c != null && pps.DueDate__c > Date.today()) {
                    isDueDateEligible = false;
                }
            } catch (Exception ex) {
                isDueDateEligible = true;
            }

            Boolean isCleared = pps.ClearedAmount__c != null && pps.ClearedAmount__c > 0;

            if (oldPps != null &&
                String.isBlank(oldPps.RefDocno__c) &&
                String.isNotBlank(pps.RefDocno__c) &&
                !pps.IsTaxInvoiceSent__c &&
                (isDueDateEligible || isCleared)) {
                scheduleIds.add(pps.Id);
            }
        }

        if (!scheduleIds.isEmpty()) {
            Set<Id> eligibleIds = getEligibleScheduleIds(scheduleIds);
            enqueueTaxInvoiceEmailJob(eligibleIds, new Set<Id>());
        }
    }

    /**
     * Static entry point: Called from LeasingOtherChargesTriggerHelper when SAP syncs RefDocno__c.
     */
    public static void processLateOtherChargeSync(List<LeasingOrdersOtherCharges__c> newList, Map<Id, LeasingOrdersOtherCharges__c> oldMap) {
        getInstance().handleLateOtherChargeSync(newList, oldMap);
    }

    /**
     * Instance handler for Late Other Charge Sync.
     */
    public void handleLateOtherChargeSync(List<LeasingOrdersOtherCharges__c> newList, Map<Id, LeasingOrdersOtherCharges__c> oldMap) {
        if (newList == null || oldMap == null) {
            return;
        }

        Date cutoffDate = getTaxInvoiceCutoffDate();
        Set<Id> chargeIds = new Set<Id>();
        for (LeasingOrdersOtherCharges__c oc : newList) {
            try {
                if (oc.DueDate__c != null && oc.DueDate__c < cutoffDate) {
                    continue;
                }
            } catch (Exception ex) {}
            LeasingOrdersOtherCharges__c oldOc = oldMap.get(oc.Id);
            Boolean isDueDateEligible = true;
            try {
                if (oc.DueDate__c != null && oc.DueDate__c > Date.today()) {
                    isDueDateEligible = false;
                }
            } catch (Exception ex) {
                isDueDateEligible = true;
            }

            Boolean isCleared = oc.ClearedAmount__c != null && oc.ClearedAmount__c > 0;

            if (oldOc != null &&
                String.isBlank(oldOc.RefDocno__c) &&
                String.isNotBlank(oc.RefDocno__c) &&
                !oc.IsTaxInvoiceSent__c &&
                (isDueDateEligible || isCleared)) {
                chargeIds.add(oc.Id);
            }
        }

        if (!chargeIds.isEmpty()) {
            Set<Id> eligibleIds = getEligibleOtherChargeIds(chargeIds);
            enqueueTaxInvoiceEmailJob(new Set<Id>(), eligibleIds);
        }
    }

    /**
     * Static entry point: Called from daily scheduled batches (LeasingPaymentScheduleBatch, LeasingOtherChargesBatch).
     */
    public static void processDueTaxInvoices() {
        getInstance().handleDueTaxInvoices();
    }

    /**
     * Instance handler for Due Tax Invoices.
     */
    public void handleDueTaxInvoices() {
        Set<Id> scheduleIds = getDueScheduleIds(50);
        Set<Id> chargeIds = getDueOtherChargeIds(50);
        Set<Id> pendingRefDocScheduleIds = getDueSchedulesMissingRefDoc(50);
        Set<Id> pendingRefDocChargeIds = getDueOtherChargesMissingRefDoc(50);

        if ((scheduleIds != null && !scheduleIds.isEmpty()) || 
            (chargeIds != null && !chargeIds.isEmpty()) ||
            (pendingRefDocScheduleIds != null && !pendingRefDocScheduleIds.isEmpty()) ||
            (pendingRefDocChargeIds != null && !pendingRefDocChargeIds.isEmpty())) {

            if (!System.isQueueable() && !System.isFuture()) {
                System.enqueueJob(new LeasingTaxInvoiceEmailQueueable(scheduleIds, chargeIds, pendingRefDocScheduleIds, pendingRefDocChargeIds));
            }
        }
    }

    /**
     * Enqueues the Queueable email job if within valid execution limits.
     */
    private void enqueueTaxInvoiceEmailJob(Set<Id> scheduleIds, Set<Id> otherChargeIds) {
        if ((scheduleIds != null && !scheduleIds.isEmpty()) || (otherChargeIds != null && !otherChargeIds.isEmpty())) {
            if (!System.isQueueable() && !System.isFuture()) {
                System.enqueueJob(new LeasingTaxInvoiceEmailQueueable(scheduleIds, otherChargeIds));
            }
        }
    }

    // =========================================================================
    // MONITORING & FAILURE NOTIFICATION SERVICE (V1.9)
    // =========================================================================

    public class TaxInvoiceFailureItem {
        public Id recordId { get; set; }
        public String recordName { get; set; }
        public Id orderId { get; set; }
        public String orderName { get; set; }
        public String customerName { get; set; }
        public String refDocNo { get; set; }
        public String itemType { get; set; }
        public String failureReason { get; set; }

        public TaxInvoiceFailureItem(Id recId, String recName, Id ordId, String ordName, String custName, String refDoc, String type, String reason) {
            this.recordId = recId;
            this.recordName = String.isNotBlank(recName) ? recName : '-';
            this.orderId = ordId;
            this.orderName = String.isNotBlank(ordName) ? ordName : '-';
            this.customerName = String.isNotBlank(custName) ? custName : 'Customer';
            this.refDocNo = String.isNotBlank(refDoc) ? refDoc : 'Pending SAP Sync';
            this.itemType = String.isNotBlank(type) ? type : 'Tax Invoice';
            this.failureReason = String.isNotBlank(reason) ? reason : 'Unknown Issue';
        }
    }

    public class TaxInvoiceSummaryReport {
        public Date reportDate { get; set; }
        public Integer totalDueSchedules { get; set; }
        public Integer totalDueCharges { get; set; }
        public Integer totalSentSchedules { get; set; }
        public Integer totalSentCharges { get; set; }
        public List<TaxInvoiceFailureItem> failedItems { get; set; }

        public TaxInvoiceSummaryReport() {
            this.reportDate = Date.today();
            this.totalDueSchedules = 0;
            this.totalDueCharges = 0;
            this.totalSentSchedules = 0;
            this.totalSentCharges = 0;
            this.failedItems = new List<TaxInvoiceFailureItem>();
        }

        public Integer totalDue() {
            return (totalDueSchedules != null ? totalDueSchedules : 0) + 
                   (totalDueCharges != null ? totalDueCharges : 0);
        }

        public Integer totalSent() {
            return (totalSentSchedules != null ? totalSentSchedules : 0) + 
                   (totalSentCharges != null ? totalSentCharges : 0);
        }

        public Integer totalFailed() {
            return failedItems != null ? failedItems.size() : 0;
        }

        public Boolean hasFailures() {
            return totalFailed() > 0;
        }

        public void addFailedItem(Id recId, String recName, Id ordId, String ordName, String custName, String refDoc, String type, String reason) {
            if (this.failedItems == null) {
                this.failedItems = new List<TaxInvoiceFailureItem>();
            }
            this.failedItems.add(new TaxInvoiceFailureItem(recId, recName, ordId, ordName, custName, refDoc, type, reason));
        }
    }

    /**
     * Builds the Monitoring & Failure Summary Email to Kannan & Mohanakannan.
     */
    public Messaging.SingleEmailMessage buildSummaryEmail(TaxInvoiceSummaryReport report) {
        if (report == null) {
            return null;
        }

        List<String> toRecipients = getSummaryRecipients();
        List<String> ccRecipients = getSummaryCCRecipients();

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(toRecipients);
        if (!ccRecipients.isEmpty()) {
            mail.setCcAddresses(ccRecipients);
        }

        String formattedDate = DateTime.newInstance(report.reportDate.year(), report.reportDate.month(), report.reportDate.day()).format('dd/MM/yyyy');
        String subject = (report.hasFailures())
            ? '[Action Required] Daily Tax Invoice Automation - ' + report.totalFailed() + ' Failure(s) Detected (' + formattedDate + ')'
            : 'Daily Tax Invoice Automation Summary - ' + formattedDate;

        mail.setSubject(subject);

        try {
            OrgWideEmailAddress owea = EmailService.getInstance().getOrgWideEmailAddressByDisplayName(Constants.BLOOM_NO_REPLY_LABEL);
            if (owea != null) {
                mail.setOrgWideEmailAddressId(owea.Id);
            }
        } catch (Exception ex) {}

        mail.setHtmlBody(buildSummaryEmailHtml(report, formattedDate));
        return mail;
    }

    /**
     * Sends the Monitoring & Failure Summary Email via EmailService.
     */
    public void sendTaxInvoiceDailySummaryEmail(TaxInvoiceSummaryReport report) {
        if (report == null) {
            return;
        }
        try {
            Messaging.SingleEmailMessage mail = buildSummaryEmail(report);
            if (mail != null) {
                EmailService.getInstance().sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
            }
        } catch (Exception ex) {
            ErrorLogHandler.logError('LeasingTaxInvoiceNotificationService', 'sendTaxInvoiceDailySummaryEmail', ex, '');
        }
    }

    /**
     * Static entry point for the daily scheduled summary (runs once per day at morning ~8-9 AM).
     * Consolidates all today's due Rent Schedules and Other Charges into a single summary email.
     */
    public static void sendScheduledDailyTaxInvoiceSummary() {
        getInstance().handleScheduledDailyTaxInvoiceSummary();
    }

    /**
     * Queries today's eligible due invoices (sent vs unsent/failed) and sends one consolidated email.
     */
    public void handleScheduledDailyTaxInvoiceSummary() {
        TaxInvoiceSummaryReport report = new TaxInvoiceSummaryReport();
        report.reportDate = Date.today();

        List<PaymentPlanSchedule__c> dueSchedules = [
            SELECT Id, Name, RefDocno__c, IsTaxInvoiceSent__c,
                   LeasingOrder__c, LeasingOrder__r.Name,
                   LeasingOrder__r.Account__c,
                   LeasingOrder__r.Account__r.Name,
                   LeasingOrder__r.Account__r.IsPersonAccount,
                   LeasingOrder__r.Account__r.PersonContactId,
                   LeasingOrder__r.Account__r.PersonEmail,
                   LeasingOrder__r.Account__r.CompanyEmail__c,
                   LeasingOrder__r.Account__r.Email__c
            FROM PaymentPlanSchedule__c
            WHERE DueDate__c = TODAY
            AND LeasingOrder__r.Status__c NOT IN ('Terminated', 'Cancelled', 'Under renewal Process')
            AND LeasingOrder__r.Lease_Terminated__c != true
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
        ];

        List<LeasingOrdersOtherCharges__c> dueCharges = [
            SELECT Id, Name, RefDocno__c, IsTaxInvoiceSent__c,
                   LeasingOrder__c, LeasingOrder__r.Name,
                   LeasingOrder__r.Account__c,
                   LeasingOrder__r.Account__r.Name,
                   LeasingOrder__r.Account__r.IsPersonAccount,
                   LeasingOrder__r.Account__r.PersonContactId,
                   LeasingOrder__r.Account__r.PersonEmail,
                   LeasingOrder__r.Account__r.CompanyEmail__c,
                   LeasingOrder__r.Account__r.Email__c
            FROM LeasingOrdersOtherCharges__c
            WHERE DueDate__c = TODAY
            AND LeasingOrder__r.Status__c NOT IN ('Cancelled', 'Under renewal Process')
            AND (
                LeasingOrder__r.PropertyUsage__c IN :ELIGIBLE_PROPERTY_USAGES
                OR (LeasingOrder__r.PropertyUsage__c = 'Residential' AND isVATApplied__c = true)
            )
        ];

        report.totalDueSchedules = dueSchedules.size();
        report.totalDueCharges = dueCharges.size();

        Set<Id> corporateAccountIds = new Set<Id>();
        for (PaymentPlanSchedule__c pps : dueSchedules) {
            if (!pps.IsTaxInvoiceSent__c && String.isNotBlank(pps.RefDocno__c) &&
                pps.LeasingOrder__r?.Account__c != null && pps.LeasingOrder__r.Account__r.IsPersonAccount != true) {
                corporateAccountIds.add(pps.LeasingOrder__r.Account__c);
            }
        }
        for (LeasingOrdersOtherCharges__c oc : dueCharges) {
            if (!oc.IsTaxInvoiceSent__c && String.isNotBlank(oc.RefDocno__c) &&
                oc.LeasingOrder__r?.Account__c != null && oc.LeasingOrder__r.Account__r.IsPersonAccount != true) {
                corporateAccountIds.add(oc.LeasingOrder__r.Account__c);
            }
        }

        Map<Id, String> corporateEmailByAccountId = new Map<Id, String>();
        if (!corporateAccountIds.isEmpty()) {
            for (Contact c : [
                SELECT Id, Email, AccountId, PrimaryContact__c
                FROM Contact
                WHERE AccountId IN :corporateAccountIds
                AND Email != null
                ORDER BY PrimaryContact__c DESC, CreatedDate ASC
            ]) {
                if (!corporateEmailByAccountId.containsKey(c.AccountId)) {
                    corporateEmailByAccountId.put(c.AccountId, c.Email);
                }
            }
        }

        for (PaymentPlanSchedule__c pps : dueSchedules) {
            if (pps.IsTaxInvoiceSent__c) {
                report.totalSentSchedules++;
            } else {
                String reason = resolveUnsentReason(pps.RefDocno__c, pps.LeasingOrder__r?.Account__r, corporateEmailByAccountId);
                report.addFailedItem(
                    pps.Id,
                    pps.Name,
                    pps.LeasingOrder__c,
                    pps.LeasingOrder__r?.Name,
                    pps.LeasingOrder__r?.Account__r?.Name,
                    pps.RefDocno__c,
                    'Rent Installment',
                    reason
                );
            }
        }

        for (LeasingOrdersOtherCharges__c oc : dueCharges) {
            if (oc.IsTaxInvoiceSent__c) {
                report.totalSentCharges++;
            } else {
                String reason = resolveUnsentReason(oc.RefDocno__c, oc.LeasingOrder__r?.Account__r, corporateEmailByAccountId);
                report.addFailedItem(
                    oc.Id,
                    oc.Name,
                    oc.LeasingOrder__c,
                    oc.LeasingOrder__r?.Name,
                    oc.LeasingOrder__r?.Account__r?.Name,
                    oc.RefDocno__c,
                    'Other Charge',
                    reason
                );
            }
        }

        if (report.totalDue() > 0 || report.hasFailures()) {
            sendTaxInvoiceDailySummaryEmail(report);
        }
    }

    private String resolveUnsentReason(String refDocNo, Account acc, Map<Id, String> corporateEmailByAccountId) {
        if (String.isBlank(refDocNo)) {
            return 'SAP Invoice Number (RefDoc) Pending on Due Date';
        }
        String tenantEmail;
        if (acc != null) {
            if (acc.IsPersonAccount == true) {
                tenantEmail = String.isNotBlank(acc.PersonEmail) ? acc.PersonEmail : acc.Email__c;
            } else {
                tenantEmail = corporateEmailByAccountId.get(acc.Id);
                if (String.isBlank(tenantEmail) && String.isNotBlank(acc.CompanyEmail__c)) {
                    tenantEmail = acc.CompanyEmail__c;
                }
                if (String.isBlank(tenantEmail) && String.isNotBlank(acc.Email__c)) {
                    tenantEmail = acc.Email__c;
                }
            }
        }
        if (String.isBlank(tenantEmail)) {
            return 'Customer Email Missing on Account / Primary Contact';
        }
        return 'Email Delivery / PDF Generation Failed (RefDoc & Email Present)';
    }

    public static List<String> getSummaryRecipients() {
        List<String> recipients = new List<String>();
        try {
            String labelVal = System.Label.get('', 'TaxInvoiceFailureNotificationRecipients', 'en_US');
            if (String.isNotBlank(labelVal)) {
                for (String email : labelVal.split(',')) {
                    if (String.isNotBlank(email)) recipients.add(email.trim());
                }
            }
        } catch (Exception ex) {}
        if (recipients.isEmpty()) {
            recipients.add('kparthasarathy@bloomholding.com');
        }
        return recipients;
    }

    public static List<String> getSummaryCCRecipients() {
        List<String> ccRecipients = new List<String>();
        try {
            String labelVal = System.Label.get('', 'TaxInvoiceFailureNotificationCC', 'en_US');
            if (String.isNotBlank(labelVal)) {
                for (String email : labelVal.split(',')) {
                    if (String.isNotBlank(email)) ccRecipients.add(email.trim());
                }
            }
        } catch (Exception ex) {}
        return ccRecipients;
    }

    private String buildSummaryEmailHtml(TaxInvoiceSummaryReport report, String formattedDate) {
        String baseUrl = URL.getOrgDomainUrl().toExternalForm();

        String statusBadge = report.hasFailures()
            ? '<span style="background-color:#e74c3c;color:#ffffff;padding:4px 10px;border-radius:4px;font-weight:bold;font-size:12px;">ATTENTION REQUIRED</span>'
            : '<span style="background-color:#27ae60;color:#ffffff;padding:4px 10px;border-radius:4px;font-weight:bold;font-size:12px;">ALL SUCCESSFUL</span>';

        String html = '<html><head><style>' +
            'body { font-family: Helvetica, Arial, sans-serif; background-color: #f4f6f9; margin: 0; padding: 20px; }' +
            '.container { max-width: 800px; margin: 0 auto; background-color: #ffffff; border-radius: 8px; border: 1px solid #e1e4e8; overflow: hidden; }' +
            '.header { background-color: #0b2545; color: #ffffff; padding: 20px 25px; }' +
            '.content { padding: 25px; }' +
            '.kpi-table { width: 100%; border-collapse: collapse; margin-bottom: 25px; }' +
            '.kpi-card { width: 32%; padding: 15px; border-radius: 6px; text-align: center; }' +
            '.kpi-num { font-size: 26px; font-weight: bold; margin-top: 5px; }' +
            '.detail-table { width: 100%; border-collapse: collapse; font-size: 13px; margin-top: 15px; }' +
            '.detail-table th { background-color: #f1f3f5; color: #333333; text-align: left; padding: 10px; border-bottom: 2px solid #dee2e6; }' +
            '.detail-table td { padding: 10px; border-bottom: 1px solid #e9ecef; }' +
            '.footer { background-color: #f8f9fa; padding: 15px 25px; font-size: 12px; color: #6c757d; border-top: 1px solid #e1e4e8; }' +
            '</style></head><body>' +
            '<div class="container">' +
            '<div class="header">' +
            '<table width="100%"><tr>' +
            '<td><h2 style="margin:0;font-size:20px;">Bloom Holding - Daily Tax Invoice Automation Summary</h2><p style="margin:5px 0 0 0;font-size:13px;opacity:0.85;">Date: ' + formattedDate + '</p></td>' +
            '<td align="right">' + statusBadge + '</td>' +
            '</tr></table>' +
            '</div>' +
            '<div class="content">' +
            '<p style="margin:0 0 15px 0;font-size:14px;color:#333;">Dear Kannan,</p>' +
            '<p style="margin:0 0 20px 0;font-size:14px;color:#555;">Please find the daily execution summary for automated Tax Invoice email delivery to tenants below:</p>' +
            '<table class="kpi-table"><tr>' +
            '<td class="kpi-card" style="background-color: #e8f4fd; border: 1px solid #b8daff;">' +
            '<div style="font-size:12px;color:#004085;font-weight:bold;text-transform:uppercase;">Total Due / Matured</div>' +
            '<div class="kpi-num" style="color:#004085;">' + report.totalDue() + '</div>' +
            '<div style="font-size:11px;color:#666;">Rent: ' + (report.totalDueSchedules != null ? report.totalDueSchedules : 0) + ' | Other: ' + (report.totalDueCharges != null ? report.totalDueCharges : 0) + '</div>' +
            '</td>' +
            '<td width="2%"></td>' +
            '<td class="kpi-card" style="background-color: #d4edda; border: 1px solid #c3e6cb;">' +
            '<div style="font-size:12px;color:#155724;font-weight:bold;text-transform:uppercase;">Successfully Sent</div>' +
            '<div class="kpi-num" style="color:#155724;">' + report.totalSent() + '</div>' +
            '<div style="font-size:11px;color:#666;">Rent: ' + (report.totalSentSchedules != null ? report.totalSentSchedules : 0) + ' | Other: ' + (report.totalSentCharges != null ? report.totalSentCharges : 0) + '</div>' +
            '</td>' +
            '<td width="2%"></td>' +
            '<td class="kpi-card" style="background-color: ' + (report.hasFailures() ? '#f8d7da' : '#f8f9fa') + '; border: 1px solid ' + (report.hasFailures() ? '#f5c6cb' : '#dee2e6') + ';">' +
            '<div style="font-size:12px;color:' + (report.hasFailures() ? '#721c24' : '#6c757d') + ';font-weight:bold;text-transform:uppercase;">Failed / Action Required</div>' +
            '<div class="kpi-num" style="color:' + (report.hasFailures() ? '#721c24' : '#6c757d') + ';">' + report.totalFailed() + '</div>' +
            '<div style="font-size:11px;color:#666;">' + (report.hasFailures() ? 'Requires review' : 'No errors') + '</div>' +
            '</td>' +
            '</tr></table>';

        if (report.hasFailures()) {
            html += '<h3 style="margin:25px 0 10px 0;font-size:15px;color:#721c24;">Flagged Records Requiring Attention (' + report.totalFailed() + ')</h3>' +
                '<p style="margin:0 0 10px 0;font-size:13px;color:#666;">The following invoices could not be delivered to tenants automatically. Please click the record link to update the customer contact details or verify SAP invoice posting:</p>' +
                '<table class="detail-table">' +
                '<thead><tr>' +
                '<th>Contract / Order</th>' +
                '<th>Customer Name</th>' +
                '<th>Installment / Charge</th>' +
                '<th>SAP RefDoc #</th>' +
                '<th>Reason / Action Needed</th>' +
                '</tr></thead><tbody>';

            for (TaxInvoiceFailureItem item : report.failedItems) {
                String orderLink = (item.orderId != null)
                    ? '<a href="' + baseUrl + '/lightning/r/LeasingOrder__c/' + item.orderId + '/view" style="color:#0070d2;font-weight:bold;text-decoration:none;">' + item.orderName + '</a>'
                    : item.orderName;

                String sObjName = (item.recordId != null) ? item.recordId.getSObjectType().getDescribe().getName() : 'PaymentPlanSchedule__c';
                String recLink = (item.recordId != null)
                    ? '<a href="' + baseUrl + '/lightning/r/' + sObjName + '/' + item.recordId + '/view" style="color:#0070d2;text-decoration:none;">' + item.recordName + '</a>'
                    : item.recordName;

                html += '<tr>' +
                    '<td>' + orderLink + '</td>' +
                    '<td>' + item.customerName + '</td>' +
                    '<td>' + recLink + '<br/><span style="font-size:11px;color:#888;">' + item.itemType + '</span></td>' +
                    '<td>' + item.refDocNo + '</td>' +
                    '<td><span style="color:#c0392b;font-weight:bold;">' + item.failureReason + '</span></td>' +
                    '</tr>';
            }
            html += '</tbody></table>';
        } else {
            html += '<div style="background-color:#d4edda;border:1px solid #c3e6cb;padding:12px 15px;border-radius:4px;color:#155724;font-size:13px;margin-top:15px;">' +
                '<strong>Great news!</strong> All mature invoices due for today were successfully rendered and dispatched to tenants with zero failures.' +
                '</div>';
        }

        html += '<p style="margin:25px 0 0 0;font-size:13px;color:#555;">Best Regards,<br/><strong>Bloom Leasing Automation</strong></p>' +
            '</div>' +
            '<div class="footer">' +
            'This is an automated system report dispatched from Bloom Holding Salesforce CRM. Inquiries can be directed to the Salesforce Applications team.' +
            '</div>' +
            '</div></body></html>';

        return html;
    }
}