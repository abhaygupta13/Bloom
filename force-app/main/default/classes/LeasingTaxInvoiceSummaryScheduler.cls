/***
Class       : LeasingTaxInvoiceSummaryScheduler
Author      : Rushikesh Jadhav
Description : Schedulable job to dispatch the single consolidated Daily Tax Invoice
              Automation Summary email once per morning (around 8:00 - 9:00 AM GST).
TestClass   : LeasingTaxInvoiceNotificationTest
****************************************************************************************************************/
public without sharing class LeasingTaxInvoiceSummaryScheduler implements Schedulable {
    public void execute(SchedulableContext sc) {
        LeasingTaxInvoiceNotificationService.sendScheduledDailyTaxInvoiceSummary();
    }
}