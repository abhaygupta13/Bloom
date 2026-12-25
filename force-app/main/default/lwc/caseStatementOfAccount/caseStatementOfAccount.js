import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import SALES_ORDER_FIELD from '@salesforce/schema/Case.Sales_Order__c';
import StatementOfAccountPreview from 'c/statementOfAccountPreview';
import generateAndAttachPdf from '@salesforce/apex/ServiceRequestController.generateSOAAndAttachPdf';

export default class CaseStatementOfAccount extends LightningElement {
    @api recordId;
    identifier = 'generateStatement';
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
                generation.catch(error => console.error('SOA generation failed', error));

                await StatementOfAccountPreview.open({
                    size: 'full',
                    description: 'Statement of Account Preview',
                    recordId: knownSalesOrderId
                });
            } else {
                const salesOrderId = await generation;
                await StatementOfAccountPreview.open({
                    size: 'full',
                    description: 'Statement of Account Preview',
                    recordId: salesOrderId
                });
            }
        } catch (error) {
            console.error('SOA action failed', error);
        } finally {
            this._isRunning = false;
        }
    }
}