import { LightningElement, api, track } from 'lwc';

import { CloseActionScreenEvent } from 'lightning/actions';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getGeneratedLeadDocumentTypes
    from '@salesforce/apex/DocGenController.getGeneratedLeadDocumentTypes';

import sendLeadDocForSignature
    from '@salesforce/apex/DocGenController.sendLeadDocForSignature';


export default class LeadDocuSignGenerator extends LightningElement {

    @api recordId;

    @track selectedValues = [];

    @track options = [];

    @track isLoading = false;

    records = [];


    connectedCallback() {

        setTimeout(() => {

            if (this.recordId) {

                console.log(
                    'Lead recordId:',
                    this.recordId
                );

                this.loadGeneratedDocuments();

            } else {

                console.error(
                    'Lead recordId is undefined'
                );
            }

        }, 0);
    }


    loadGeneratedDocuments() {

        this.isLoading = true;

        getGeneratedLeadDocumentTypes({
            leadId: this.recordId
        })
        .then(result => {

            console.log(
                'Generated Lead Document Types:',
                JSON.stringify(result)
            );

            this.records = result || [];

            this.options = this.records.map(doc => ({

                label: doc.Type__c,

                value: doc.Id

            }));

        })
        .catch(error => {

            console.error(
                'Error loading generated documents:',
                error
            );

            this.dispatchEvent(
                new ShowToastEvent({

                    title: 'Error retrieving documents',

                    message:
                        error?.body?.message ||
                        error?.message ||
                        'Unable to retrieve generated documents.',

                    variant: 'error'
                })
            );

        })
        .finally(() => {

            this.isLoading = false;
        });
    }


    handleCheckboxChange(event) {

        const selectedValue =
            event.target.value;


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


    async handleSign() {

        if (!this.selectedValues.length) {

            this.dispatchEvent(
                new ShowToastEvent({

                    title: 'Error',

                    message:
                        'Please select a document to send for signature.',

                    variant: 'error'
                })
            );

            return;
        }


        this.isLoading = true;


        try {

            /*
             * Get the selected DocumentType__c records.
             *
             * This is exactly what
             * sendLeadDocForSignature() expects.
             */
            const selectedRecords =
                this.records.filter(record =>
                    this.selectedValues.includes(record.Id)
                );


            if (!selectedRecords.length) {

                throw new Error(
                    'Selected document types could not be found.'
                );
            }


            console.log(
                'Selected DocumentType records:',
                JSON.stringify(selectedRecords)
            );


            /*
             * Send documents to DocuSign.
             */
            await sendLeadDocForSignature({

                leadId: this.recordId,

                documentTypeRecords: selectedRecords

            });


            this.dispatchEvent(
                new ShowToastEvent({

                    title: 'Success',

                    message:
                        'Document sent for signature successfully.',

                    variant: 'success'
                })
            );


            this.dispatchEvent(
                new CloseActionScreenEvent()
            );

        }
        catch (error) {

            console.error(
                'Error sending Lead document for signature:',
                error
            );


            this.dispatchEvent(
                new ShowToastEvent({

                    title: 'Error sending document',

                    message:
                        error?.body?.message ||
                        error?.message ||
                        'Unable to send document for signature.',

                    variant: 'error'
                })
            );

        }
        finally {

            this.isLoading = false;
        }
    }


    handleCancel() {

        this.dispatchEvent(
            new CloseActionScreenEvent()
        );
    }
}