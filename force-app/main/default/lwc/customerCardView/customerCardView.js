import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import getAccountProfileView from '@salesforce/apex/AccountController.getAccountProfileView';
import updateAccountCardView from '@salesforce/apex/AccountController.updateAccountCardView';

export default class CustomerCardView extends LightningElement {
    _recordId;
    account;
    errorMessage;
    isLoading = false;
    isSaving = false;
    hasLoaded = false;

    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        if (value && value !== this._recordId) {
            this._recordId = value;
            this.loadAccount();
        }
    }

    get showSpinner() {
        return this.isLoading || this.isSaving;
    }

    get canEditPreferences() {
        return this.account?.canEditPreferences === true;
    }
    
    get isToggleDisabled() {
        return this.isSaving || !this.canEditPreferences;
    }

    async loadAccount() {
        this.isLoading = true;
        this.errorMessage = undefined;
        try {
            const result = await getAccountProfileView({ recordId: this._recordId });
            this.account = JSON.parse(result);
        } catch (error) {
            this.account = undefined;
            this.errorMessage = this.reduceError(error);
        } finally {
            this.isLoading = false;
            this.hasLoaded = true;
        }
    }

    get emailIconClass() {
    return this.buildIconClass(this.account?.hasOptedOutOfEmail);
    }

    get smsIconClass() {
        return this.buildIconClass(this.account?.hasOptedOutOfSMS);
    }

    get whatsAppIconClass() {
        return this.buildIconClass(this.account?.hasOptedOutOfWhatsApp);
    }

    get callIconClass() {
        return this.buildIconClass(this.account?.hasDoNotCall);
    }

    // buildIconClass(isOn) {
    //     return isOn
    //         ? 'slds-m-right_small opt-icon opt-icon_active'
    //         : 'slds-m-right_small opt-icon';
    // }
    buildIconClass(isOn) {
        return isOn ? 'opt-icon opt-icon_active' : 'opt-icon';
    }

    async handleToggleChange(event) {
        if (!this.canEditPreferences) {
            return;
        }
        const fieldKey = event.target.dataset.field;
        const newValue = event.detail.checked;
        const previousAccount = this.account;

       
        this.account = { ...this.account, [fieldKey]: newValue };
        this.isSaving = true;
        try {
            await updateAccountCardView({ accountViewJSON: JSON.stringify(this.account) });
            this.showToast('Success', 'Account updated successfully!', 'success');
            await notifyRecordUpdateAvailable([{ recordId: this._recordId }]);
        } catch (error) {
            
            this.account = previousAccount;
            this.showToast('Error', this.reduceError(error), 'error');
        } finally {
            this.isSaving = false;
        }
    }

    reduceError(error) {
        const body = error && error.body;
        if (Array.isArray(body)) {
            return body.map((e) => e.message).join(', ');
        }
        if (body && typeof body.message === 'string') {
            return body.message;
        }
        return (error && error.message) || 'Unknown error';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant, mode: 'dismissable' })
        );
    }
}