import { LightningElement, api, track } from 'lwc';

import { CloseActionScreenEvent } from 'lightning/actions';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getDocumentTypeRecords
    from '@salesforce/apex/DocGenController.getDocumentTypeRecords';

import generateDocument
    from '@salesforce/apex/DocGenController.generateDocument';


export default class LeadDocumentGenerator extends LightningElement {

    @api recordId;

    @track selectedValues = [];

    @track options = [];

    @track isLoading = false;

    records = [];


    connectedCallback() {

        setTimeout(() => {

            if (this.recordId) {

                this.loadDocumentTypes();

            }

        }, 0);
    }


    loadDocumentTypes() {

        this.isLoading = true;

        getDocumentTypeRecords({
            recordId: this.recordId
        })
        .then(result => {

            this.records = result;

            this.options = result.map(doc => ({
                label: doc.Type__c,
                value: doc.Id
            }));

        })
        .catch(error => {

            this.showError(
                'Error retrieving document types',
                error
            );

        })
        .finally(() => {

            this.isLoading = false;

        });
    }


    handleCheckboxChange(event) {

        const selectedValue = event.target.value;

        if (event.target.checked) {

            this.selectedValues = [
                ...this.selectedValues,
                selectedValue
            ];

        } else {

            this.selectedValues =
                this.selectedValues.filter(
                    value => value !== selectedValue
                );
        }
    }


    async handleGenerate() {

        if (!this.selectedValues.length) {

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please select a document type.',
                    variant: 'error'
                })
            );

            return;
        }

        this.isLoading = true;

        try {

            const selectedRecords =
                this.records.filter(record =>
                    this.selectedValues.includes(record.Id)
                );


            for (const selectedRecord of selectedRecords) {

                console.log(
                    'Generating document:',
                    selectedRecord.Type__c
                );

                await generateDocument({

                    deliveryOptionId:
                        selectedRecord.DeliveryOption__c,

                    templateId:
                        selectedRecord.DocGenPackage__c,

                    recordId:
                        this.recordId,

                    documentName:
                        selectedRecord.Type__c
                });
            }


            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message:
                        'Document generation request submitted successfully.',
                    variant: 'success'
                })
            );

            this.dispatchEvent(
                new CloseActionScreenEvent()
            );

        } catch (error) {

            this.showError(
                'Error generating document',
                error
            );

        } finally {

            this.isLoading = false;
        }
    }


    handleCancel() {

        this.dispatchEvent(
            new CloseActionScreenEvent()
        );
    }


    showError(title, error) {

        this.dispatchEvent(
            new ShowToastEvent({

                title: title,

                message:
                    error?.body?.message ||
                    error?.message ||
                    'An unexpected error occurred.',

                variant: 'error'

            })
        );
    }
}