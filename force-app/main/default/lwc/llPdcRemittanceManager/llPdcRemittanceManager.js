import { LightningElement, api, track } from 'lwc';
import getInitData from '@salesforce/apex/LLPDCRemittanceController.getInitData';
import saveRemittancesBatch from '@salesforce/apex/LLPDCRemittanceController.saveRemittancesBatch';
import deleteRemittance from '@salesforce/apex/LLPDCRemittanceController.deleteRemittance';
import getLandlordDetails from '@salesforce/apex/LLPDCRemittanceController.getLandlordDetails';
import sendHandoverAckDocuSign from '@salesforce/apex/LLPDCRemittanceController.sendHandoverAckDocuSign';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class LlPdcRemittanceManager extends LightningElement {
    @api recordId;

    @track isLoading = true;
    @track isSaving = false;
    @track isDocuSignModalOpen = false;
    @track isDocuSignSending = false;
    @track docusignForm = {
        name: '',
        email: ''
    };

    @track isThirdParty = false;
    @track collectionMethod = '';
    @track isTaggingEnabled = false;
    @track currencyCode = 'AED';

    @track paymentSchedules = [];
    @track savedRemittances = [];
    @track rows = [];

    connectedCallback() {
        this.loadData();
    }

    getTodayDate() {
        const today = new Date();
        const year = today.getFullYear();
        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');
        return `${year}-${month}-${day}`;
    }

    getStatusBadgeClass(status) {
        if (!status) return 'status-badge-bloom';
        const lower = status.toLowerCase();
        if (lower.includes('acknowledged')) {
            return 'status-badge-green';
        }
        if (lower.includes('submitted')) {
            return 'status-badge-yellow';
        }
        return 'status-badge-bloom';
    }

    getStatusBadgeStyle(status) {
        if (!status) {
            return 'background-color: #ab2e1c !important; color: #ffffff !important; font-weight: bold !important; border-radius: 4px; padding: 3px 10px; display: inline-block;';
        }
        const lower = status.toLowerCase();
        if (lower.includes('acknowledged')) {
            return 'background-color: #2e844a !important; color: #ffffff !important; font-weight: bold !important; border-radius: 4px; padding: 3px 10px; display: inline-block;';
        }
        if (lower.includes('submitted')) {
            return 'background-color: #fe9339 !important; color: #ffffff !important; font-weight: bold !important; border-radius: 4px; padding: 3px 10px; display: inline-block;';
        }
        return 'background-color: #ab2e1c !important; color: #ffffff !important; font-weight: bold !important; border-radius: 4px; padding: 3px 10px; display: inline-block;';
    }

    async loadData() {
        this.isLoading = true;
        try {
            const data = await getInitData({ leasingOrderId: this.recordId });
            this.isThirdParty = data.isThirdParty;
            this.collectionMethod = data.collectionMethod;
            this.isTaggingEnabled = data.isTaggingEnabled;
            this.currencyCode = data.currencyCode || 'AED';
            this.paymentSchedules = data.paymentSchedules || [];
            this.savedRemittances = data.remittances || [];

            this.buildGridRows();
        } catch (error) {
            this.showToast('Error Loading Data', error.body?.message || error.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    buildGridRows() {
        const gridRows = [];
        const remittancesByScheduleId = new Map();
        const adHocRemittances = [];

        // Map existing remittances
        for (const rem of this.savedRemittances) {
            if (rem.PaymentPlanSchedule__c) {
                remittancesByScheduleId.set(rem.PaymentPlanSchedule__c, rem);
            } else {
                adHocRemittances.push(rem);
            }
        }

        // 1. Populate rows for each Payment Plan Schedule
        if (this.paymentSchedules && this.paymentSchedules.length > 0) {
            for (const pps of this.paymentSchedules) {
                const existing = remittancesByScheduleId.get(pps.Id);
                if (existing) {
                    gridRows.push({
                        id: existing.Id,
                        key: existing.Id,
                        isAdHoc: false,
                        paymentScheduleId: pps.Id,
                        installmentName: pps.Name,
                        dueDate: pps.DueDate__c,
                        chequeNumber: existing.ChequeNumber__c || '',
                        bankName: existing.BankName__c || '',
                        chequeDate: existing.ChequeDate__c || pps.DueDate__c || this.getTodayDate(),
                        amount: existing.Amount__c != null ? existing.Amount__c : pps.Amount__c,
                        status: (existing.Status__c === 'Received by Bloom' || existing.Status__c === 'Received') ? 'Cheque collected by Bloom' : (existing.Status__c || 'Cheque collected by Bloom'),
                        statusBadgeClass: this.getStatusBadgeClass(existing.Status__c || 'Cheque collected by Bloom'),
                        statusBadgeStyle: this.getStatusBadgeStyle(existing.Status__c || 'Cheque collected by Bloom'),
                        remarks: existing.Remarks__c || ''
                    });
                } else {
                    gridRows.push({
                        id: null,
                        key: 'pps_' + pps.Id,
                        isAdHoc: false,
                        paymentScheduleId: pps.Id,
                        installmentName: pps.Name,
                        dueDate: pps.DueDate__c,
                        chequeNumber: '',
                        bankName: '',
                        chequeDate: pps.DueDate__c || this.getTodayDate(),
                        amount: pps.Amount__c,
                        status: 'Cheque collected by Bloom',
                        statusBadgeClass: this.getStatusBadgeClass('Cheque collected by Bloom'),
                        statusBadgeStyle: this.getStatusBadgeStyle('Cheque collected by Bloom'),
                        remarks: ''
                    });
                }
            }
        }

        // 2. Add existing ad-hoc remittances (not linked to any schedule)
        for (const rem of adHocRemittances) {
            gridRows.push({
                id: rem.Id,
                key: rem.Id,
                isAdHoc: true,
                paymentScheduleId: null,
                installmentName: '',
                dueDate: null,
                chequeNumber: rem.ChequeNumber__c || '',
                bankName: rem.BankName__c || '',
                chequeDate: rem.ChequeDate__c || this.getTodayDate(),
                amount: rem.Amount__c,
                status: (rem.Status__c === 'Received by Bloom' || rem.Status__c === 'Received') ? 'Cheque collected by Bloom' : (rem.Status__c || 'Cheque collected by Bloom'),
                statusBadgeClass: this.getStatusBadgeClass(rem.Status__c || 'Cheque collected by Bloom'),
                statusBadgeStyle: this.getStatusBadgeStyle(rem.Status__c || 'Cheque collected by Bloom'),
                remarks: rem.Remarks__c || ''
            });
        }

        // If no payment schedules and no remittances, create 1 blank ad-hoc row
        if (gridRows.length === 0) {
            gridRows.push({
                id: null,
                key: 'adhoc_' + Date.now(),
                isAdHoc: true,
                paymentScheduleId: null,
                installmentName: '',
                dueDate: null,
                chequeNumber: '',
                bankName: '',
                chequeDate: this.getTodayDate(),
                amount: '',
                status: 'Cheque collected by Bloom',
                statusBadgeClass: this.getStatusBadgeClass('Cheque collected by Bloom'),
                statusBadgeStyle: this.getStatusBadgeStyle('Cheque collected by Bloom'),
                remarks: ''
            });
        }

        this.rows = gridRows;
    }

    // Getters for Metrics Bar
    get hasSavedRemittances() {
        return this.savedRemittances && this.savedRemittances.length > 0;
    }

    get savedChequesCount() {
        return this.savedRemittances.length;
    }

    get enteredChequesCount() {
        return this.rows.filter(r => r.chequeNumber && r.chequeNumber.trim() !== '').length;
    }

    get totalRemittanceAmount() {
        return this.rows.reduce((sum, r) => {
            if (r.chequeNumber && r.chequeNumber.trim() !== '') {
                return sum + (Number(r.amount) || 0);
            }
            return sum;
        }, 0);
    }

    get totalRemittanceAmountFormatted() {
        return `${this.currencyCode} ${this.totalRemittanceAmount.toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
    }

    get totalInstallmentsCount() {
        return this.paymentSchedules.length;
    }

    get taggedInstallmentsCount() {
        const taggedScheduleIds = new Set(
            this.rows
                .filter(r => r.paymentScheduleId && r.chequeNumber && r.chequeNumber.trim() !== '')
                .map(r => r.paymentScheduleId)
        );
        return taggedScheduleIds.size;
    }

    // Table Row Input Change Handler
    handleRowFieldChange(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        const val = event.target.value;

        if (this.rows[index]) {
            this.rows[index][field] = val;
            this.rows = [...this.rows];
        }
    }

    // Quick fill bank name across all empty rows
    handleQuickFillBank() {
        const firstFilled = this.rows.find(r => r.bankName && r.bankName.trim() !== '');
        if (!firstFilled) {
            this.showToast('Quick Fill Bank', 'Please enter a Bank Name in at least one row first.', 'info');
            return;
        }
        const bankNameToApply = firstFilled.bankName.trim();
        let updatedCount = 0;
        this.rows = this.rows.map(row => {
            if (!row.bankName || row.bankName.trim() === '') {
                updatedCount++;
                return { ...row, bankName: bankNameToApply };
            }
            return row;
        });

        this.showToast('Bank Name Applied', `Applied "${bankNameToApply}" to ${updatedCount} empty row(s).`, 'success');
    }

    // Add ad-hoc cheque row
    handleAddRow() {
        this.rows = [
            ...this.rows,
            {
                id: null,
                key: 'adhoc_' + Date.now(),
                isAdHoc: true,
                paymentScheduleId: null,
                installmentName: '',
                dueDate: null,
                chequeNumber: '',
                bankName: '',
                chequeDate: this.getTodayDate(),
                amount: '',
                status: 'Cheque collected by Bloom',
                statusBadgeClass: this.getStatusBadgeClass('Cheque collected by Bloom'),
                statusBadgeStyle: this.getStatusBadgeStyle('Cheque collected by Bloom'),
                remarks: ''
            }
        ];
    }

    // Remove unsaved ad-hoc row
    handleRemoveAdHocRow(event) {
        const index = parseInt(event.target.dataset.index, 10);
        this.rows.splice(index, 1);
        this.rows = [...this.rows];
    }

    // Clear schedule row inputs
    handleClearRow(event) {
        const index = parseInt(event.target.dataset.index, 10);
        if (this.rows[index]) {
            this.rows[index].chequeNumber = '';
            this.rows[index].bankName = '';
            this.rows[index].remarks = '';
            this.rows = [...this.rows];
        }
    }

    // Delete a saved cheque from database
    async handleDeleteRow(event) {
        const remittanceId = event.currentTarget?.dataset?.id || event.target?.dataset?.id;
        const index = parseInt(event.currentTarget?.dataset?.index || event.target?.dataset?.index, 10);
        if (!remittanceId) return;

        this.isLoading = true;
        try {
            await deleteRemittance({ remittanceId });
            this.showToast('Deleted', 'Landlord Cheque deleted successfully.', 'success');

            // Instantly clear/remove row from UI state so it disappears with zero lag
            if (!isNaN(index) && this.rows[index]) {
                const row = this.rows[index];
                if (row.isAdHoc) {
                    this.rows.splice(index, 1);
                } else {
                    this.rows[index] = {
                        ...row,
                        id: null,
                        key: 'pps_' + row.paymentScheduleId,
                        chequeNumber: '',
                        bankName: '',
                        remarks: '',
                        status: 'Cheque collected by Bloom',
                        statusBadgeClass: this.getStatusBadgeClass('Cheque collected by Bloom'),
                        statusBadgeStyle: this.getStatusBadgeStyle('Cheque collected by Bloom')
                    };
                }
                this.rows = [...this.rows];
            }
            this.savedRemittances = this.savedRemittances.filter(r => r.Id !== remittanceId);

            // Fetch fresh data from server
            await this.loadData();
        } catch (error) {
            this.showToast('Error Deleting Cheque', error.body?.message || error.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Save All Entered Cheques in Batch
    async handleSaveAllRemittances() {
        const rowsToSave = this.rows.filter(r => r.chequeNumber && r.chequeNumber.trim() !== '');

        if (rowsToSave.length === 0) {
            this.showToast('Nothing to Save', 'Please enter a Cheque Number for at least one installment before saving.', 'warning');
            return;
        }

        // Validate each row to save
        for (const row of rowsToSave) {
            if (!row.chequeDate) {
                this.showToast('Validation Error', `Please provide Cheque Date for Cheque #${row.chequeNumber}`, 'error');
                return;
            }
            if (row.amount === null || row.amount === '' || Number(row.amount) <= 0) {
                this.showToast('Validation Error', `Please provide a valid Amount for Cheque #${row.chequeNumber}`, 'error');
                return;
            }
        }

        this.isSaving = true;
        try {
            const payload = rowsToSave.map(row => {
                const record = {
                    sobjectType: 'LLPDCRemittance__c',
                    LeasingOrder__c: this.recordId,
                    PaymentPlanSchedule__c: row.paymentScheduleId || null,
                    ChequeNumber__c: row.chequeNumber.trim(),
                    ChequeDate__c: row.chequeDate,
                    BankName__c: row.bankName ? row.bankName.trim() : '',
                    Amount__c: Number(row.amount),
                    Status__c: row.status || 'Cheque collected by Bloom',
                    Remarks__c: row.remarks ? row.remarks.trim() : ''
                };
                if (row.id) {
                    record.Id = row.id;
                }
                return record;
            });

            await saveRemittancesBatch({ remittances: payload, leasingOrderId: this.recordId });
            this.showToast('Success', `Saved ${payload.length} Landlord Cheque(s) successfully.`, 'success');
            await this.loadData();
        } catch (error) {
            this.showToast('Error Saving Cheques', error.body?.message || error.message, 'error');
        } finally {
            this.isSaving = false;
        }
    }

    // Preview Visualforce Acknowledgement PDF
    handlePreviewLetter() {
        window.open(`/apex/LLChequeHandoverAck?id=${this.recordId}`, '_blank');
    }

    // DocuSign Modal and Send Handler
    async handleOpenDocuSignModal() {
        this.isLoading = true;
        try {
            const details = await getLandlordDetails({ leasingOrderId: this.recordId });
            this.docusignForm = {
                name: details.landlordName || '',
                email: details.landlordEmail || ''
            };
            this.isDocuSignModalOpen = true;
        } catch (error) {
            this.showToast('Error', error.body?.message || error.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleCloseDocuSignModal() {
        this.isDocuSignModalOpen = false;
    }

    handleDocuSignFormChange(event) {
        const field = event.target.name;
        if (field === 'landlordName') {
            this.docusignForm.name = event.target.value;
        } else if (field === 'landlordEmail') {
            this.docusignForm.email = event.target.value;
        }
    }

    async handleSendDocuSign() {
        if (!this.docusignForm.email) {
            this.showToast('Validation Error', 'Landlord Email is required for DocuSign.', 'error');
            return;
        }

        this.isDocuSignSending = true;
        try {
            await sendHandoverAckDocuSign({
                leasingOrderId: this.recordId,
                recipientEmail: this.docusignForm.email,
                recipientName: this.docusignForm.name
            });
            this.showToast('Success', 'DocuSign envelope sent successfully to Landlord.', 'success');
            this.isDocuSignModalOpen = false;
            await this.loadData();
        } catch (error) {
            this.showToast('Error Sending DocuSign', error.body?.message || error.message, 'error');
        } finally {
            this.isDocuSignSending = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}