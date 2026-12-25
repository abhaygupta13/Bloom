import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import SALES_ORDER_FIELD from '@salesforce/schema/Case.Sales_Order__c';
import ReceiptStatementPreview from 'c/receiptStatementPreview';
import generateAndAttachPdf from '@salesforce/apex/ServiceRequestController.generateReceiptAndAttachPdf';

export default class CaseReceiptStatement extends LightningElement {
    @api recordId;
    identifier = 'SalesReceiptPDFPage';
    _isRunning = false;

    @wire(getRecord, { recordId: '$recordId', fields: [SALES_ORDER_FIELD] })
    caseRecord;

    @api async invoke() {
        if (this._isRunning) {
            return;
        }
        this._isRunning = true;

        const knownSalesOrderId = getFieldValue(this.caseRecord?.data, SALES_ORDER_FIELD);

        try {
            const generation = generateAndAttachPdf({
                caseId: this.recordId,
                identifier: this.identifier
            });

            if (knownSalesOrderId) {
                generation.catch(error => console.error('Receipt generation failed', error));

                await ReceiptStatementPreview.open({
                    size: 'full',
                    description: 'Receipt Statement Preview',
                    recordId: knownSalesOrderId
                });
            } else {
                const salesOrderId = await generation;
                await ReceiptStatementPreview.open({
                    size: 'full',
                    description: 'Receipt Statement Preview',
                    recordId: salesOrderId
                });
            }
        } catch (error) {
            console.error('Receipt action failed', error);
        } finally {
            this._isRunning = false;
        }
    }
}