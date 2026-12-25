import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

import sendRegistrationEmail from '@salesforce/apex/ResidentController.sendRegistrationEmail';

export default class SendANPRRegistrationEmailAction extends LightningElement {

    @api recordId;
    showLoading = false;

    handleConfirm() {
        if (this.showLoading) {
            return;
        }
        this.showLoading = true;
        sendRegistrationEmail({ residentId: this.recordId })
            .then(() => {
                this.showToast('Success', 'ANPR registration email sent successfully.', 'success');
                this.dispatchEvent(new CloseActionScreenEvent());
            })
            .catch(error => {
                this.showToast('Error', error?.body?.message || 'Something went wrong.', 'error');
            })
            .finally(() => {
                this.showLoading = false;
            });
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}